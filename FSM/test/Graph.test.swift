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

	@Test("AlgebricNode: Equatable")
	func test_AlgebricNode_Equatable() throws {
		let literal = only([[[.literal(Self.symbol(1))]]]);
		#expect(literal == only([[[.literal(Self.symbol(1))]]]))
		#expect(literal != only([[[.literal(Self.symbol(2))]]]))
	}

	@Test("Creation of a graph from two unrelated nodes")
	func init_two_nodes() throws {
	}

	@Test("Export a CFGArray")
	func toCFGArray() throws {
	}
}
