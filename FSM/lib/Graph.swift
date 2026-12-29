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

	public init(rules: Array<Array<Array<Term>>>) {
		// TODO: Verify that every term points to a real array index
		self.init(rulelist: rules);
	}

	public init<T: Hashable>(cfg: CFGNamed<T, Alphabet>) {
		// Go through `cfg` and assign each defined symbol to a rule index.
		// A start symbol with no entry is the empty language.
		// A referenced name with no definition is rejected.
		var forwards = Dictionary<Int, T>();
		var backwards = Array<T>();

		func assign(_ symbol: T) -> Int {
			if let existing = backwards.firstIndex(of: symbol) {
				return existing;
			}
			let index = backwards.count;
			backwards.append(symbol);
			forwards[index] = symbol;
			return index;
		}

		for symbol in cfg.start {
			_ = assign(symbol);
		}
		for symbol in cfg.rules.keys {
			_ = assign(symbol);
		}
		let rules: Array<Rule> = forwards.keys.sorted().map { index in
			let symbol = forwards[index]!;
			let alternatives = cfg.rules[symbol] ?? [];
			return alternatives.map { alternative in
				alternative.map { element in
					switch element {
					case .terminal(let terminal):
						return Term.literal(terminal);
					case .nonterminal(let name):
						guard let target = backwards.firstIndex(of: name) else {
							preconditionFailure("rule is not defined");
						}
						return Term.rule(target);
					}
				}
			};
		};
		self.init(rulelist: rules);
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
		fatalError("Unimplemented");
	}
}
