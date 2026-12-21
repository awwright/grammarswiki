import Testing
// Only test the public interface, no @testable
import FSM

@Suite("AlgebraicGraph Tests") struct AlgebraicGraphTests {
	typealias Alphabet = ClosedRangeAlphabet<UInt8>;
	typealias Graph = AlgebricGraph<Alphabet>;
	typealias Node = AlgebricNode<Alphabet>;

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

	@Test("Creation of a graph from two unrelated nodes")
	func init_two_nodes() throws {
	}

	@Test("Export a CFGArray")
	func toCFGArray() throws {
	}
}
