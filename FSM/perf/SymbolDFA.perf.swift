import XCTest
import FSM

class DFA_Derive_Performance: XCTestCase {
	func get_reference() -> SymbolDFA<Character> {
		SymbolDFA<Character>([
			"a", "ab", "abc", "abcd", "abcde", "abcdef", "abcdefg", "abcdefgh", "abcdefghi",
			"b", "bc", "bcd", "bcde", "bcdef", "bcdefg", "bcdefgh", "bcdefghi",
		].map { Array($0) }).minimized()
	}

	func test_builtin() {
		let reference = get_reference()
		var val: SymbolDFA<Character> = .init()
		measure {
			// Please test the value of val outside the measurement so that
			// (1) it doesn't get optimized out in Release mode and
			// (2) so the assertion isn't counted towards the test
			val = reference.derive(reference)
		}
		XCTAssertEqual(val.states.count, 9)
		XCTAssertEqual(Array(val).count, 37)
	}

	func test_union_from_finals() {
		let reference = get_reference()
		var val: DFA<SymbolAlphabet<Character>> = .init()
		measure {
			val = SymbolDFA.union(reference.finals.map {
				source in reference.subpaths(source: source, target: reference.finals).minimized()
			});
		}
		XCTAssertEqual(val.states.count, 37)
		XCTAssertEqual(val.minimized().states.count, 9)
		XCTAssertEqual(Array(val).count, 37)
	}
}
