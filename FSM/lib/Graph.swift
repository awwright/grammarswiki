/// A set of context-free grammars and the rules necessary to generate them.
///
/// Each Node is a context-free grammar, uniquely identified by its productions and terms in each production.
///
/// A graph uniquely identified by the set of its nodes.
/// A node is a literal or a list of productions. A production is its ordered list of terms, which is a list of nodes.
///
/// A rule with an empty list of productions is the empty language.
/// A rule with one empty production matches the empty string.
///
/// Public surfaces for this struct shall be limited to:
/// - The set of nodes
/// - The ordered productions of a defined node
/// - The terms of a production
/// - Hashable and Equatable
/// - Computations performed on top of these surfaces
/// - Arbitrary information in debug descriptions
public struct AlgebraicGraph<Alphabet: AlphabetProtocol & Hashable> {
	public typealias Node = AlgebraicNode<Alphabet>

	/// An arrow to a value in the graph.
	///
	/// All literals are implicitly in the graph, and providing a literal symbol identifies which one.
	public enum Term: Hashable {
		case literal(Alphabet.SymbolClass)
		case rule(Int)
	}

	typealias Rule = Array<Array<Term>>

	/// Storage for the list of nodes. Term.index is interperted as a
	fileprivate let rulelist: Array<Rule>

	public var nodes: Set<Node> {
		return Set(rulelist.indices.map { Node(graph: self, index: $0) });
	}

	public init() {
		self.rulelist = [];
	}

	public init(rules: Array<Array<Array<Term>>>) {
		// TODO: Verify that every term points to a real array index
		self.init(rulelist: rules);
	}

	public init<T: ParserSource>(cfg: T) where T.Alphabet == Alphabet {
		self = Self.map(cfg: cfg).graph;
	}

	public static func map<T: ParserSource>(cfg: T) -> (graph: Self, nodes: Dictionary<T.Variable, Node>) where T.Alphabet == Alphabet {
		// Walk `cfg` from its start symbols and assign each reached variable a rule index.
		// A variable with no productions is the empty language.
		var backwards = Array<T.Variable>();

		func assign(_ symbol: T.Variable) -> Int {
			if let existing = backwards.firstIndex(of: symbol) {
				return existing;
			}
			let index = backwards.count;
			backwards.append(symbol);
			return index;
		}

		for symbol in cfg.start {
			_ = assign(symbol);
		}
		var rules: Array<Rule> = [];
		var index = 0;
		while index < backwards.count {
			let symbol = backwards[index];
			let alternatives = cfg.alternatives(for: symbol);
			rules.append(alternatives.map { alternative in
				alternative.map { element in
					switch element {
					case .terminal(let terminal):
						return Term.literal(terminal);
					case .nonterminal(let name):
						return Term.rule(assign(name));
					}
				}
			});
			index += 1;
		}
		let graph = self.init(rulelist: rules);
		return (graph, Dictionary(uniqueKeysWithValues: backwards.enumerated().map{ ($0.element, Node(graph: graph, index: $0.offset)) }));
	}

	fileprivate init(rulelist: Array<Array<Array<Term>>>) {
		self.rulelist = rulelist;
	}

	public init(rulelist: Array<Array<Array<Node>>>) {
		fatalError("Unimplemented");
	}

	public static func union(_ graphs: Array<Self>) -> Self {
		var combined: Array<Rule> = [];
		for graph in graphs {
			let offset = combined.count;
			for rule in graph.rulelist {
				let shifted: Rule = rule.map { production in
					production.map { term in
						switch term {
						case .literal(let symbol):
							return Term.literal(symbol);
						case .rule(let index):
							return Term.rule(index + offset);
						}
					}
				};
				combined.append(shifted);
			}
		}
		return Self(rulelist: combined);
	}

	public static func union(_ graphs: Self...) -> Self {
		return Self.union(graphs);
	}
}

extension AlgebraicGraph: Hashable {
	public static func == (lhs: Self, rhs: Self) -> Bool {
		if lhs.rulelist == rhs.rulelist {
			return true;
		}
		return lhs.nodes == rhs.nodes;
	}

	public func hash(into hasher: inout Hasher) {
		hasher.combine(self.nodes);
	}
}

/// A particular Node, defined in terms of underlying storage
///
/// The value is the encoding of the whole graph paired with the slot. Two slots of one encoding are different variables. The same slot of the same encoding is the same variable, including when another constructor built it. A variable has no public initializer.
public struct AlgebraicNode<Alphabet: AlphabetProtocol & Hashable> {
	public typealias Graph = AlgebraicGraph<Alphabet>

	fileprivate let graph: Graph
	fileprivate let index: Int

	/// The empty language
	public init() {
		self.graph = Graph(rules: [[]]);
		self.index = 0;
	}

	/// The empty language
	fileprivate init(graph: Graph, index: Int) {
		self.graph = graph;
		self.index = index;
	}

	fileprivate init(rules: Array<Array<Array<Graph.Term>>>, index: Int = 0) {
		self.graph = Graph(rules: rules);
		self.index = index;
	}

	/// The empty language: one rule with no productions.
	public static var empty: Self {
		Self(rules: [[]]);
	}

	/// The language of the empty string: one rule with one empty production.
	public static var epsilon: Self {
		Self(rules: [[[]]]);
	}

	public init<T: ParserSource>(cfg: T) where T.Alphabet == Alphabet {
		let (_, nodes) = Graph.map(cfg: cfg);
		precondition(cfg.start.count <= 1);
		if cfg.start.isEmpty {
			self = .init();
		}
		else {
			self = nodes[cfg.start.first!]!;
		}
	}
}

extension AlgebraicNode: Hashable {
	public static func == (lhs: Self, rhs: Self) -> Bool {
		if lhs.graph.rulelist == rhs.graph.rulelist && lhs.index == rhs.index {
			// The same item in the same array is the same node
			return true;
		}
		// Otherwise the reachable productions match, up to how rule slots are numbered.
		// Walk both graphs in the same discovery order and stop at the first difference.
		var lhsBackwards = [lhs.index];
		var rhsBackwards = [rhs.index];
		var lhsForwards = [lhs.index: 0];
		var rhsForwards = [rhs.index: 0];
		var i = 0;
		while i < lhsBackwards.count {
			let lhsIndex = lhsBackwards[i];
			let rhsIndex = rhsBackwards[i];
			let lhsRule: Graph.Rule = lhs.graph.rulelist.indices.contains(lhsIndex) ? lhs.graph.rulelist[lhsIndex] : [];
			let rhsRule: Graph.Rule = rhs.graph.rulelist.indices.contains(rhsIndex) ? rhs.graph.rulelist[rhsIndex] : [];
			if lhsRule.count != rhsRule.count {
				return false;
			}
			for (lhsProduction, rhsProduction) in zip(lhsRule, rhsRule) {
				if lhsProduction.count != rhsProduction.count {
					return false;
				}
				for (lhsTerm, rhsTerm) in zip(lhsProduction, rhsProduction) {
					switch (lhsTerm, rhsTerm) {
					case (.literal(let lhsSymbol), .literal(let rhsSymbol)):
						if lhsSymbol != rhsSymbol {
							return false;
						}
					case (.rule(let lhsTarget), .rule(let rhsTarget)):
						let lhsId: Int;
						if let existing = lhsForwards[lhsTarget] {
							lhsId = existing;
						} else {
							lhsId = lhsForwards.count;
							lhsForwards[lhsTarget] = lhsId;
							lhsBackwards.append(lhsTarget);
						}
						let rhsId: Int;
						if let existing = rhsForwards[rhsTarget] {
							rhsId = existing;
						} else {
							rhsId = rhsForwards.count;
							rhsForwards[rhsTarget] = rhsId;
							rhsBackwards.append(rhsTarget);
						}
						if lhsId != rhsId {
							return false;
						}
					default:
						return false;
					}
				}
			}
			i += 1;
		}
		return true;
	}

	public func hash(into hasher: inout Hasher) {
		// bimap of hashed incicies <--> graph indices
		var backwards = [self.index];
		var forwards = [self.index: 0];
		var i = 0;
		while i < backwards.count {
			let index = backwards[i];
			let rule = self.graph.rulelist[index];
			hasher.combine(0);
			for production in rule {
				hasher.combine(1);
				for term in production {
					switch term {
					case .literal(let symbol):
						hasher.combine(2);
						hasher.combine(symbol);
					case .rule(let index):
						hasher.combine(3);
						let j: Int;
						if let existing = forwards[index] {
							j = existing;
						} else {
							j = forwards.count;
							forwards[index] = j;
							backwards.append(index);
						}
						hasher.combine(j);
					}
				}
			}
			i += 1;
		}
	}
}

extension AlgebraicNode: ParserSource {
	public typealias Variable = Self
	public var start: [AlgebraicNode<Alphabet>] { [self] }
	public func alternatives(for variable: AlgebraicNode<Alphabet>) -> Array<Array<Element>> {
		// Verify that the provided node is in the same graph as this node, the only time there will be good performance
		precondition(variable.graph == self.graph);
		return variable.graph.rulelist[variable.index].map { production in
			production.map { term in
				switch term {
				case .literal(let symbol):
					return Element.terminal(symbol);
				case .rule(let index):
					return Element.nonterminal(Self(graph: variable.graph, index: index));
				}
			}
		};
	}
}

extension AlgebraicNode: RegularGrammar {
	public typealias Symbol = Alphabet.Symbol;
	public static func singleton(_ element: Alphabet.Symbol) -> AlgebraicNode<Alphabet> {
		Self(rules: [[[.literal(Alphabet.symbol(element))]]])
	}

	public static func range(_ element: Alphabet.SymbolClass) -> AlgebraicNode<Alphabet> {
		Self(rules: [[[.literal(element)]]])
	}

	/// No nodes is the empty language. One node is that node. More than one node is a new rule with one alternative per operand. A definition is not spliced in.
	public static func union(_ elements: Array<Self>) -> Self {
		switch elements.count {
			case 0: .empty;
			case 1: elements[0];
			default: Self.introduced(elements) { refs in refs.map { [$0] }; };
		}
	}

	/// No nodes is the empty string. One node is that node. More than one node is a new rule whose one alternative is the operands in order. A definition is not spliced in.
	public static func concatenate(_ elements: Array<Self>) -> Self {
		switch elements.count {
			case 0: .epsilon;
			case 1: elements[0];
			default: Self.introduced(elements) { refs in [refs]; };
		}
	}

	/// The empty string, or `self` followed by this rule. One new rule is added. `self` is not spliced in.
	public func star() -> Self {
		Self.introduced([self]) { refs in
			[[], [refs[0], .rule(0)]];
		}
	}

	/// This node with every production written back to front.
	public func reversed() -> Self {
		precondition(graph.rulelist.indices.contains(index), "rule is not defined");
		let reversedRules: Array<Graph.Rule> = graph.rulelist.map { productions in
			productions.map { Array($0.reversed()) };
		};
		return Self(graph: Graph(rules: reversedRules), index: index);
	}

	/// A new first rule whose alternatives are `productions`, then the rules of the operands.
	///
	/// `productions` receives one reference per operand. The new rule is index 0, so a production may refer to `.rule(0)` for that rule. Equal operand nodes share one slot. Rules already stored in the same list stay shared. A definition is copied by reference, not spliced.
	private static func introduced(
		_ operands: Array<Self>,
		_ productions: (Array<Graph.Term>) -> Graph.Rule
	) -> Self {
		var rules: Array<Graph.Rule> = [[]];
		var imported: Array<(rulelist: Array<Graph.Rule>, offset: Int)> = [];
		var placed: Array<(node: Self, term: Graph.Term)> = [];
		var refs: Array<Graph.Term> = [];
		refs.reserveCapacity(operands.count);

		for operand in operands {
			if let existing = placed.first(where: { $0.node == operand }) {
				refs.append(existing.term);
				continue;
			}
			let offset: Int;
			if let found = imported.first(where: { $0.rulelist == operand.graph.rulelist }) {
				offset = found.offset;
			} else {
				offset = rules.count;
				imported.append((operand.graph.rulelist, offset));
				for rule in operand.graph.rulelist {
					rules.append(rule.map { production in
						production.map { term in
							switch term {
								case .literal(let symbol): .literal(symbol);
								case .rule(let target): .rule(target + offset);
							}
						}
					});
				}
			}
			let term = Graph.Term.rule(operand.index + offset);
			placed.append((operand, term));
			refs.append(term);
		}
		rules[0] = productions(refs);
		return Self(rules: rules, index: 0);
	}
}

extension AlgebraicNode {
	public func toCFGArray() -> CFGArray<Alphabet> {
		precondition(graph.rulelist.indices.contains(index), "rule is not defined");
		var order: Array<Int> = [index];
		var seen: Set<Int> = [index];
		var cursor = 0;
		while cursor < order.count {
			let rule = order[cursor];
			cursor += 1;
			for production in graph.rulelist[rule] {
				for case .rule(let target) in production {
					precondition(graph.rulelist.indices.contains(target), "rule \(target) is not defined");
					if seen.insert(target).inserted {
						order.append(target);
					}
				}
			}
		}
		let remap = Dictionary(uniqueKeysWithValues: order.enumerated().map { ($1, $0) });
		let rules: Array<CFGArray<Alphabet>.Rule> = order.map { rule in
			graph.rulelist[rule].map { production in
				production.map { term in
					switch term {
					case .literal(let symbol): .terminal(symbol);
					case .rule(let target): .nonterminal(remap[target]!);
					}
				}
			}
		};
		return CFGArray(start: 0, rules: rules);
	}
}
