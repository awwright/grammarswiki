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
		let (graph, nodes) = Graph.map(cfg: cfg);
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
		// TODO: Test for hash collisions too
		return lhs.hashValue == rhs.hashValue;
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
