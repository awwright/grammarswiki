import Testing
// Only test the public interface, no @testable
import FSM

@Suite("AlgebraicGraph Tests") struct AlgebraicGraphTests {
	typealias Alphabet = ClosedRangeAlphabet<UInt8>;
	typealias Graph = AlgebricGraph<Alphabet>;
	typealias Node = AlgebricNode<Alphabet>;

	@Test("creation from a CFG")
	func init_cfg() throws {
	}

	@Test("Creation of a graph from two unrelated nodes")
	func init_two_nodes() throws {
	}

	@Test("Export a CFGArray")
	func toCFGArray() throws {
	}
}
