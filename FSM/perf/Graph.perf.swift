import XCTest
import FSM

class AlgebraicGraphPerformance: XCTestCase {
	typealias Alphabet = ClosedRangeAlphabet<UInt8>;
	typealias Graph = AlgebraicGraph<Alphabet>;
	typealias Node = AlgebraicNode<Alphabet>;

	private static func symbol(_ value: UInt8) -> Alphabet.SymbolClass {
		Alphabet.symbol(value)
	}

	/// Build a chain/DAG of `count` rules where rule `i` references `i - 1` (and `i - 2` when available).
	private static func makeChainRules(count: Int) -> Array<Array<Array<Graph.Term>>> {
		var rules: Array<Array<Array<Graph.Term>>> = [];
		rules.reserveCapacity(count);
		for i in 0..<count {
			let lit = Term.literal(Self.symbol(UInt8(i % 251)));
			if i == 0 {
				rules.append([[lit]]);
			} else if i == 1 {
				rules.append([[.rule(0), lit]]);
			} else {
				rules.append([[.rule(i - 1), lit], [.rule(i - 2), lit]]);
			}
		}
		return rules;
	}

	/// Build a strongly connected cycle of `count` rules where every node reaches all `count` rules.
	private static func makeCycleRules(count: Int) -> Array<Array<Array<Graph.Term>>> {
		var rules: Array<Array<Array<Graph.Term>>> = [];
		rules.reserveCapacity(count);
		for i in 0..<count {
			let next = (i + 1) % count;
			let lit = Term.literal(Self.symbol(UInt8(i % 251)));
			rules.append([[.rule(next), lit], [lit]]);
		}
		return rules;
	}

	/// Reverse the rule order and remap all `.rule(index)` references so the graph is structurally identical.
	private static func reversedRules(_ rules: Array<Array<Array<Graph.Term>>>) -> Array<Array<Array<Graph.Term>>> {
		let count = rules.count;
		return rules.reversed().map { rule in
			rule.map { production in
				production.map { term in
					switch term {
					case .literal(let symbol):
						return .literal(symbol);
					case .rule(let index):
						return .rule(count - 1 - index);
					}
				}
			}
		};
	}

	private typealias Term = Graph.Term;

	func test_nodes_chain() {
		let graph = Graph(rules: Self.makeChainRules(count: 200));
		measure {
			let nodes = graph.nodes;
			XCTAssertEqual(nodes.count, 200);
		}
	}

	func test_graph_equality_identical() {
		let rules = Self.makeChainRules(count: 200);
		let g1 = Graph(rules: rules);
		let g2 = Graph(rules: rules);
		measure {
			XCTAssertTrue(g1 == g2);
		}
	}

	func test_graph_equality_reordered_chain() {
		let rules = Self.makeChainRules(count: 200);
		let g1 = Graph(rules: rules);
		let g2 = Graph(rules: Self.reversedRules(rules));
		measure {
			XCTAssertTrue(g1 == g2);
		}
	}

	func test_graph_equality_reordered_cycle() {
		let rules = Self.makeCycleRules(count: 100);
		let g1 = Graph(rules: rules);
		let g2 = Graph(rules: Self.reversedRules(rules));
		measure {
			XCTAssertTrue(g1 == g2);
		}
	}

	func test_graph_hash_set_insertion() {
		let rules = Self.makeChainRules(count: 100);
		let g1 = Graph(rules: rules);
		let g2 = Graph(rules: Self.reversedRules(rules));
		measure {
			let set: Set<Graph> = [g1, g2];
			XCTAssertEqual(set.count, 1);
		}
	}

	func test_node_equality_reordered_cycle() {
		let rules = Self.makeCycleRules(count: 150);
		let g1 = Graph(rules: rules);
		let g2 = Graph(rules: Self.reversedRules(rules));
		let nodes1 = Array(g1.nodes);
		let nodes2 = g2.nodes;
		measure {
			for node in nodes1 {
				XCTAssertTrue(nodes2.contains(node));
			}
		}
	}

	func test_graph_union() {
		let graphs = (0..<20).map { offset in
			Graph(rules: (0..<20).map { i in
				[[.literal(Self.symbol(UInt8((offset * 20 + i) % 251)))]]
			})
		};
		measure {
			let combined = Graph.union(graphs);
			XCTAssertEqual(combined.nodes.count, 251);
		}
	}
}
