import Testing
// Only test the public interface, no @testable
import FSM

@Suite("AlgebraicGraph Tests") struct AlgebraicGraphTests {
	typealias Alphabet = ClosedRangeAlphabet<UInt8>;
	typealias Graph = AlgebraicGraph<Alphabet>;
	typealias Node = AlgebraicNode<Alphabet>;

	private static func symbol(_ value: UInt8) -> Alphabet.SymbolClass {
		Alphabet.symbol(value)
	}

	private func only(_ rules: Array<Array<Array<Graph.Term>>>) -> Node {
		let found = Graph(rules: rules).nodes;
		precondition(found.count == 1);
		return found.first!;
	}

	@Test("creation from a CFG")
	func init_cfg() throws {
		let a = Self.symbol(1);
		let b = Self.symbol(2);

		let literal: CFG<Alphabet> = [
			"S": [[.terminal(a)]],
		];
		#expect(Node(cfg: literal) == only([[[.literal(a)]]]));
		#expect(Graph(cfg: literal).nodes == Graph(rules: [[[.literal(a)]]]).nodes);

		let empty: CFG<Alphabet> = [
			"S": [],
		];
		#expect(Node(cfg: empty) == Node.empty);
		#expect(Graph(cfg: empty).nodes == Set([Node.empty]));

		let epsilon: CFG<Alphabet> = [
			"S": [[]],
		];
		#expect(Node(cfg: epsilon) == Node.epsilon);
		#expect(Graph(cfg: epsilon).nodes == Set([Node.epsilon]));

		let named: CFG<Alphabet> = [
			"S": [[.nonterminal("A"), .terminal(b)]],
			"A": [[.terminal(a)]],
		];
		let renamed: CFG<Alphabet> = [
			"Start": [[.nonterminal("Letter"), .terminal(b)]],
			"Letter": [[.terminal(a)]],
		];
		let expected = Graph(rules: [
			[[.rule(1), .literal(b)]],
			[[.literal(a)]],
		]);
		#expect(expected.nodes.contains(Node(cfg: named)));
		#expect(Node(cfg: named) == Node(cfg: renamed));
		#expect(Graph(cfg: named).nodes == expected.nodes);

		let recursive: CFG<Alphabet> = [
			"S": [[], [.terminal(a), .nonterminal("S")]],
		];
		#expect(Node(cfg: recursive) == only([[[], [.literal(a), .rule(0)]]]));

		let unreachable = CFG<Alphabet>(start: "S", rules: [
			"S": [[.terminal(a)]],
			"B": [[.terminal(b)]],
		]);
		#expect(Graph(cfg: unreachable).nodes.count == 1);
		#expect(Node(cfg: unreachable) == only([[[.literal(a)]]]));

		let shared: CFG<Alphabet> = [
			"S": [[.nonterminal("A"), .nonterminal("A")]],
			"A": [[.terminal(a)]],
		];
		#expect(Graph(cfg: shared).nodes.count == 2);
		let sharedExpected = Graph(rules: [
			[[.rule(1), .rule(1)]],
			[[.literal(a)]],
		]);
		#expect(sharedExpected.nodes.contains(Node(cfg: shared)));

		let hole: CFG<Alphabet> = [
			"S": [[.nonterminal("Missing")]],
		];
		let holeExpected = Graph(rules: [
			[[.rule(1)]],
			[],
		]);
		#expect(holeExpected.nodes.contains(Node(cfg: hole)));

		let array = CFGArray<Alphabet>(start: 0, rules: [
			[[.nonterminal(1), .terminal(b)]],
			[[.terminal(a)]],
		]);
		#expect(Node(cfg: array) == Node(cfg: named));
		#expect(Graph(cfg: array).nodes == expected.nodes);
	}

	@Test("Iterate over nodes in a graph")
	func iterate_nodes() throws {
		let empty = Graph(rules: []);
		var emptyCount = 0;
		for _ in empty.nodes {
			emptyCount += 1;
		}
		#expect(emptyCount == 0);

		let graph = Graph(rules: [
			[[.literal(Self.symbol(1))]],
			[[.literal(Self.symbol(2))]],
			[[.rule(0), .rule(1)]],
		]);
		var visited: Array<Node> = [];
		for node in graph.nodes {
			visited.append(node);
		}
		#expect(visited.count == 3);
		#expect(Set(visited) == graph.nodes);
	}

	@Test("AlgebricGraph: Equatable")
	func test_AlgebricGraph_Equatable() throws {
		#expect(Graph(rules: []) == Graph(rules: []));

		let g1 = Graph(rules: [
			[[.literal(Self.symbol(1))]],
			[[.rule(0), .literal(Self.symbol(2))]],
		]);
		let g1a = Graph(rules: [
			[[.rule(1), .literal(Self.symbol(2))]],
			[[.literal(Self.symbol(1))]],
		]);
		let g2 = Graph(rules: [
			[[.literal(Self.symbol(1))]],
			[[.rule(0), .literal(Self.symbol(3))]],
		]);

		#expect(g1 == g1a);
		#expect(g1 != g2);
		#expect(Set([g1, g1, g1a]).count == 1);
		#expect(Set([g1, g1a, g2]).count == 2);
	}

	@Test("AlgebricNode: Equatable")
	func test_AlgebricNode_Equatable() throws {
		let literal = only([[[.literal(Self.symbol(1))]]]);
		#expect(literal == only([[[.literal(Self.symbol(1))]]]))
		#expect(literal != only([[[.literal(Self.symbol(2))]]]))
	}

	@Test("AlgebricGraph.union")
	func test_union() throws {
		#expect(Graph.union([]).nodes.isEmpty);
		#expect(Graph.union().nodes.isEmpty);

		let g1 = Graph(rules: [
			[[.literal(Self.symbol(1))]],
		]);
		let g2 = Graph(rules: [
			[[.literal(Self.symbol(2))]],
			[[.rule(0), .literal(Self.symbol(3))]],
		]);
		let g3 = Graph(rules: [
			[[.literal(Self.symbol(4))]],
		]);

		let single = Graph.union([g1]);
		#expect(single.nodes == g1.nodes);

		let combined = Graph.union([g1, g2, g3]);
		#expect(combined.nodes.count == 4);

		let combinedVariadic = Graph.union(g1, g2, g3);
		#expect(combinedVariadic.nodes == combined.nodes);
	}

	@Test("Node equality across graph union")
	func test_union_preserves_node_equality() throws {
		let g1 = Graph(rules: [
			[[.literal(Self.symbol(1))]],
		]);
		let g2 = Graph(rules: [
			[[.literal(Self.symbol(2))]],
			[[.rule(0), .literal(Self.symbol(3))]],
		]);

		// Every node from the source graphs should be in the union graph too
		let combined = Graph.union(g1, g2);
		for node in g1.nodes {
			#expect(combined.nodes.contains(node));
		}
		for node in g2.nodes {
			#expect(combined.nodes.contains(node));
		}

		// Test Hashable
		let set1 = Set<Node>(Array(g1.nodes) + Array(g2.nodes));
		let set2 = Set<Node>(combined.nodes);
		#expect(set1.count == set2.count);
		#expect(set1 == set2);
	}

	@Test("Union of two graphs with the overlapping nodes")
	func test_union_overlapping_nodes() throws {
		let g1 = Graph(rules: [
			[[.literal(Self.symbol(1))]],
		]);
		let g2 = Graph(rules: [
			[[.literal(Self.symbol(1))]],
			[[.rule(0), .literal(Self.symbol(3))]],
		]);

		// Every node from the source graphs should be in the union graph too
		let combined = Graph.union(g1, g2);
		#expect(g2.nodes.count == combined.nodes.count);
		for node in g1.nodes {
			#expect(combined.nodes.contains(node));
		}
		for node in g2.nodes {
			#expect(combined.nodes.contains(node));
		}

		// Test Hashable
		let set1 = Set<Node>(Array(g1.nodes) + Array(g2.nodes));
		let set2 = Set<Node>(combined.nodes);
		#expect(set1.count == set2.count);
		#expect(set1 == set2);
	}

	@Test("Creation of a graph from two unrelated nodes")
	func init_two_nodes() throws {
	}

	@Test("Export a CFGArray")
	func toCFGArray() throws {
	}

	@Test("RegularGrammar conformance")
	func testRegularGrammar() throws {
		// See also <RegularPattern.test.swift>
		let aClass = Self.symbol(1);
		let bClass = Self.symbol(2);
		let a = Node(cfg: CFG<Alphabet>(start: "S", rules: [
			"S": [[.terminal(aClass)]],
		]));
		let b = Node(cfg: CFG<Alphabet>(start: "S", rules: [
			"S": [[.terminal(bClass)]],
		]));

		#expect(Node.union([]) == Node.empty);
		#expect(Node.union([a]) == a);
		let either = a.union(b);
		#expect(either == Node(cfg: CFG<Alphabet>(start: "S", rules: [
			"S": [[.nonterminal("A")], [.nonterminal("B")]],
			"A": [[.terminal(aClass)]],
			"B": [[.terminal(bClass)]],
		])));
		#expect(a.union(a) == Node(cfg: CFG<Alphabet>(start: "S", rules: [
			"S": [[.nonterminal("A")], [.nonterminal("A")]],
			"A": [[.terminal(aClass)]],
		])));

		#expect(Node.concatenate([]) == Node.epsilon);
		#expect(Node.concatenate([a]) == a);
		let joined = a.concatenate(b);
		#expect(joined == Node(cfg: CFG<Alphabet>(start: "S", rules: [
			"S": [[.nonterminal("A"), .nonterminal("B")]],
			"A": [[.terminal(aClass)]],
			"B": [[.terminal(bClass)]],
		])));

		let starred = a.star();
		#expect(starred == Node(cfg: CFG<Alphabet>(start: "S", rules: [
			"S": [[], [.nonterminal("A"), .nonterminal("S")]],
			"A": [[.terminal(aClass)]],
		])));

		let ab = Node(cfg: CFG<Alphabet>(start: "S", rules: [
			"S": [[.terminal(aClass), .terminal(bClass)]],
		]));
		#expect(ab.reversed().contains([2, 1]));
		#expect(ab.reversed().contains([1, 2]) == false);
		#expect(ab.reversed().reversed() == ab);

		let linked = Node(cfg: CFG<Alphabet>(start: "S", rules: [
			"S": [[.nonterminal("S"), .terminal(aClass)], [.nonterminal("T")]],
			"T": [[.terminal(bClass), .terminal(Self.symbol(3))]],
		]));
		#expect(linked.reversed().contains([1, 3, 2]));
		#expect(linked.reversed().reversed() == linked);

		let shared = Graph(rules: [
			[[], [.literal(aClass), .rule(0)]],
			[[.literal(bClass), .rule(0)]],
		]);
		let first = shared.nodes.first { $0.contains([]) && $0.contains([1]) }!;
		let second = shared.nodes.first { $0.contains([2]) && $0.contains([]) == false }!;
		let sharedChoice = first.union(second);
		#expect(sharedChoice == Node(cfg: CFG<Alphabet>(start: "Choice", rules: [
			"Choice": [[.nonterminal("First")], [.nonterminal("Second")]],
			"First": [[], [.terminal(aClass), .nonterminal("First")]],
			"Second": [[.terminal(bClass), .nonterminal("First")]],
		])));
	}
}
