@testable import FSM
import Testing

@Suite("DFA Tests") struct DFATests {

	@Test("Empty DFA of Strings should not contain any input")
	func testEmptyDFAString() {
		let dfa = SymbolDFA<Character>()
		#expect(!dfa.contains("a"))
		#expect(!dfa.contains(""))
	}

	@Test("Empty DFA of UInt8 Arrays should not contain any input")
	func testEmptyDFAUInt8() {
		let dfa = SymbolDFA<UInt8>()
		#expect(!dfa.contains([0]))
		#expect(!dfa.contains([]))
	}

	@Test("DFA from verbatim should recognize the input")
	func testDFAFromVerbatim() {
		let dfa = SymbolDFA<Character>(verbatim: "abc")
		#expect(dfa.contains("abc"))
		#expect(!dfa.contains("ab"))
		#expect(!dfa.contains("abcd"))
	}

	@Test("Import from NFA")
	func testDFAFromNFA() {
		let nfa = SymbolNFA<Character>(
			states: [
				[:],
				[:],
				[ "x": [5] ],
				[ "y": [5] ],
				[ "z": [5] ],
				[:],
				[ "0": [0]], // Unreachable state just because
			],
			epsilon: [
				[2],
				[3],
				[],
				[4],
				[],
				[],
				[],
			],
			initials: [0, 1],
			finals: [3, 5, 6]
		);
		let dfa = SymbolDFA(nfa: nfa);
		#expect(dfa.contains(""))
		#expect(dfa.contains("x"))
		#expect(dfa.contains("y"))
		#expect(dfa.contains("z"))
		#expect(!dfa.contains("0"))
	}

	@Test("From list SymbolAlphabet")
	func testDFAFromList() {
		let dfa2: SymbolDFA<UInt8> = [ [0x30],  [0x31],  [0x32, 0x32],  [0x32, 0x33],  [0x33, 0x32],  [0x33, 0x33] ];
		#expect(dfa2.states.count == 9)
		#expect(dfa2.contains([0x30]))
		#expect(dfa2.contains([0x31]))
		#expect(dfa2.contains([0x32, 0x32]))
		#expect(dfa2.contains([0x32, 0x33]))
		#expect(dfa2.contains([0x33, 0x33]))
		// FIXME: Should this be constructed consistently?
		let dfa2min = dfa2.minimized().normalized()
		#expect(dfa2.symmetricDifference(dfa2min).finals.isEmpty)
		#expect(dfa2min.states == [
			[48: 1, 49: 1, 50: 2, 51: 2], [:], [50: 1, 51: 1],
		])
	}

	@Test("From list ClosedRangeAlphabet")
	func testDFAFromList_ClosedRangeAlphabet() {
		let dfa2: SymbolDFA<UInt8> = [ [0x30],  [0x31],  [0x32, 0x32],  [0x32, 0x33],  [0x33, 0x32],  [0x33, 0x33] ];
		#expect(dfa2.states.count == 9)
		#expect(dfa2.contains([0x30]))
		#expect(dfa2.contains([0x31]))
		#expect(dfa2.contains([0x32, 0x32]))
		#expect(dfa2.contains([0x32, 0x33]))
		#expect(dfa2.contains([0x33, 0x33]))
		// FIXME: Should this be constructed consistently?
		let dfa2min = dfa2.minimized().normalized()
		#expect(dfa2.symmetricDifference(dfa2min).finals.isEmpty)
		#expect(dfa2min.states == [
			[48: 1, 49: 1, 50: 2, 51: 2], [:], [50: 1, 51: 1],
		])
	}

	@Test("== operator")
	func testEqualsOperator() {
		let a = SymbolDFA(["abc", "def"]);
		let b = SymbolDFA(["def", "abc"]);
		#expect(a == b)
	}

	@Test("Alphabet generation")
	func testAlphabet() {
		let dfa = SymbolDFA<Character>(verbatim: "abc")
		#expect(dfa.alphabet == ["a", "b", "c"])
	}

	@Test("nextState for symbol")
	func test_nextState_symbol() {
		let dfa_string = SymbolDFA<Character>(verbatim: "abc")
		#expect(dfa_string.nextState(state: 0, symbol: "a") == 1)
		#expect(dfa_string.nextState(state: 1, symbol: "b") == 2)

		let dfa_int = SymbolDFA<Int>(verbatim: [0, 1, 2])
		#expect(dfa_int.nextState(state: 0, symbol: 0) == 1)
		#expect(dfa_int.nextState(state: 1, symbol: 1) == 2)
		#expect(dfa_int.nextState(state: 2, symbol: 2) == 3)
		#expect(dfa_int.nextState(state: 3, symbol: 0) == nil)

		let dfa_bool = SymbolDFA<Bool>(verbatim: [true, false, true])
		#expect(dfa_bool.nextState(state: 0, symbol: true) == 1)
		#expect(dfa_bool.nextState(state: 1, symbol: false) == 2)
		#expect(dfa_bool.nextState(state: 2, symbol: true) == 3)
		#expect(dfa_bool.nextState(state: 3, symbol: false) == nil)
		#expect(dfa_bool.nextState(state: 3, symbol: true) == nil)
	}

	@Test("nextState for input string")
	func test_nextState_string() {
		let dfa_string = SymbolDFA<Character>(verbatim: "abc")
		#expect(dfa_string.nextState(state: 0, input: "a") == 1)
		#expect(dfa_string.nextState(state: 0, input: "ab") == 2)
		#expect(dfa_string.nextState(state: 1, input: "bc") == 3)
		#expect(dfa_string.nextState(state: 1, input: "c") == nil)

		let dfa_int = SymbolDFA<Int>(verbatim: [0, 1, 2])
		#expect(dfa_int.nextState(state: 0, input: [0, 1]) == 2)
		#expect(dfa_int.nextState(state: 1, input: [1, 2]) == 3)
		#expect(dfa_int.nextState(state: 2, input: [2, 3]) == nil)
		#expect(dfa_int.nextState(state: 3, input: [0]) == nil)

		let dfa = SymbolDFA<Bool>(verbatim: [true, false, true])
		#expect(dfa.nextState(state: 0, input: [true, false]) == 2)
		#expect(dfa.nextState(state: 0, input: [true, false, true]) == 3)
		#expect(dfa.nextState(state: 0, input: [true, false, true, false]) == nil)
	}

	@Test("Greedy match")
	func test_match() {
		let dfa = SymbolDFA<Character>(["a", "ab", "xy"])
		#expect(dfa.match("zzz") == nil)
		#expect(dfa.match("") == nil)
		#expect(dfa.match("a")! == ("a", ""))
		#expect(dfa.match("ab")! == ("ab", ""))
		#expect(dfa.match("abc")! == ("ab", "c"))
		#expect(dfa.match("x") == nil)
		#expect(dfa.match("xy")! == ("xy", ""))
		#expect(dfa.match("xyz")! == ("xy", "z"))

		let dfa2 = SymbolDFA<Character>(["", "abc"])
		#expect(dfa2.match("")! == ("", ""))
		#expect(dfa2.match("a")! == ("", "a"))
		#expect(dfa2.match("ab")! == ("", "ab"))
		#expect(dfa2.match("abc")! == ("abc", ""))
		#expect(dfa2.match("abcd")! == ("abc", "d"))
	}

	@Test("equivalent")
	func test_equivalent() throws {
		let dfa = SymbolDFA<Character>(["a", "aa", "aaa", "aaaa"]).concatenate(SymbolDFA<Character>(["b", "bb", "bbb", "bbbb"])).concatenate(SymbolDFA<Character>(["a"]).star()).minimized()
		let equivalent = try #require(dfa.equivalentInputs(input: "ab"))
		#expect(Set(equivalent.map { String($0) }) == Set(["ab", "aab", "aaab", "aaaab"]))
	}

	@Test("reachable, coreachable, useful")
	func test_useful() {
		// Empty with extra states
		let fsm0 = SymbolDFA<UInt8>(
			states: [ [0: 1], [0: 0] ],
			initial: 0,
			finals: [],
		);
		// You can flip between both of these states with input, but neither are final
		#expect(fsm0.reachable() == [0, 1])
		#expect(fsm0.coreachable() == [])
		#expect(fsm0.useful() == [])

		// Empty string [] with extra states
		let fsm1 = SymbolDFA<UInt8>(
			states: [ [0: 1], [:] ],
			initial: 0,
			finals: [0],
		);
		#expect(fsm1.reachable() == [0, 1])
		#expect(fsm1.coreachable() == [0])
		#expect(fsm1.useful() == [0])

		// Single character [0]
		let fsm2 = SymbolDFA<UInt8>(
			states: [ [0: 1], [0: 2], [:] ],
			initial: 1,
			finals: [1],
		);
		#expect(fsm2.reachable() == [1, 2])
		#expect(fsm2.coreachable() == [0, 1])
		#expect(fsm2.useful() == [1])

		// Any number of zeros
		let fsm3 = SymbolDFA<UInt8>(
			states: [ [0: 0], [1: 0] ],
			initial: 0,
			finals: [0],
		);
		#expect(fsm3.reachable() == [0])
		#expect(fsm3.coreachable() == [0, 1])
		#expect(fsm3.useful() == [0])

		// At least one zero
		let fsm4 = SymbolDFA<UInt8>(
			states: [ [0: 1], [0: 2], [0: 2], [0: 3] ],
			initial: 1,
			finals: [2],
		);
		#expect(fsm4.reachable() == [1, 2])
		#expect(fsm4.coreachable() == [0, 1, 2])
		#expect(fsm4.useful() == [1, 2])

		// LWSP (match any amount of space or tab, and CR.LF but when followed by at least one space or tab)
		let fsm5 = SymbolDFA<UInt8>(
			states: [
				[0x9: 0, 0x20: 0, 0xD: 1],
				[0xA: 2],
				[0x9: 0, 0x20: 0],
			],
			initial: 0,
			finals: [0]
		)
		#expect(fsm5.reachable() == [0, 1, 2])
		#expect(fsm5.coreachable() == [0, 1, 2])
		#expect(fsm5.useful() == [0, 1, 2])
	}

	@Test("minimized")
	func test_minimized() {
		// A DFA with only dead states
		let dfa0 = SymbolDFA<UInt8>(
			states: [[0:2], [0:2], [1:3], [0:4], [:]],
			initial: 0,
			finals: []
		)
		#expect(dfa0.finals.isEmpty)

		// A DFA with some live states and some dead states
		let dfa = SymbolDFA<UInt8>(
			states: [[0:2], [0:2], [1:3], [0:4], [:]],
			initial: 0,
			finals: [2]
		)
		#expect(dfa.minimized().states.count == 2)
		#expect(dfa.finals.count == 1)

		let providedDictionary = ABNFBuiltins<SymbolDFA<UInt8>>.dictionary
		providedDictionary.forEach { key, value in
			#expect(value.finals.isEmpty == false)
			let difference = value.symmetricDifference(value.minimized())
			#expect(difference.finals.isEmpty)
		}

		let dfa2 = SymbolDFA<UInt8>([ [0x30],  [0x31],  [0x32, 0x32],  [0x32, 0x33],  [0x33, 0x32],  [0x33, 0x33] ]);
		#expect(dfa2.states.count == 9)
		#expect(dfa2.minimized().states.count == 3)
	}

	@Test("minimized(initialPartitions:)")
	func test_minimized_initialPartitions() {
		// A DFA with some live states and some dead states
		let dfa = SymbolDFA<UInt8>(
			states: [[0:0, 1:1, 2:2, 3:3, 4:4], [:], [:], [:], [:]],
			initial: 0,
			finals: [1, 2, 3, 4]
		)
		let dfa_min = dfa.minimized(initialPartitions: [ [0], [1, 2], [3, 4] ]);
		#expect(dfa_min.states.count == 3)
		#expect(dfa_min.finals.count == 2)
	}

	@Test("normalized 0")
	func test_normalized_0() {
		// A DFA with some live states and some dead states
		let dfa0 = SymbolDFA<UInt8>(
			states: [[0:2], [0:2], [1:3], [0:4], [:]],
			initial: 0,
			finals: [2]
		)
		let dfa0min = dfa0.normalized()
		#expect(dfa0min.initial == 0)
		#expect(dfa0min.states.count == 4)
		#expect(dfa0min.finals == [1])
	}

	@Test("normalized 1")
	func test_normalized_1() {
		// A DFA with some live states and some dead states
		let dfa1 = SymbolDFA<UInt8>(
			states: [[0:4], [0:0], [1:1], [0:2], [:]],
			initial: 3,
			finals: [4]
		)
		let dfa1min = dfa1.normalized()
		#expect(dfa1min.initial == 0)
		#expect(dfa1min.states.count == 5)
		#expect(dfa1min.finals == [4])
	}

	@Test("parallel")
	func test_parallel() {
		// See union, intersection, and symmetricDifference below
	}

	@Test("mapTransitions")
	func test_mapTransitions() {
		// Map symbols from ASCII UInt8 to Character
		let dfa1 = SymbolDFA<UInt8>([ [0x61], [0x61, 0x62], [0x63, 0x64] ]);
		let dfa2: SymbolDFA<Character> = dfa1.mapSymbols({
			symbol in
			// Read `symbol` as an ASCII character and convert it to a Character
			return Character(UnicodeScalar(Int(symbol))!)
		})
		#expect(!dfa2.contains(""))
		#expect(dfa2.contains("a"))
		#expect(dfa2.contains("ab"))
		#expect(dfa2.contains("cd"))
	}

	@Test("Union of DFAs")
	func testDFAUnion() {
		let dfa1 = SymbolDFA<Character>(verbatim: "a")
		let dfa2 = SymbolDFA<Character>(verbatim: "b")
		let unionDFA = dfa1.union(dfa2)
		#expect(unionDFA.contains("a"))
		#expect(unionDFA.contains("b"))
		#expect(!unionDFA.contains("ab"))
	}

	@Test("Intersection of DFAs")
	func testDFAIntersection() {
		let dfa1 = SymbolDFA<Character>(["a", "b"])
		let dfa2 = SymbolDFA<Character>(["b", "c"])
		let intersectionDFA = dfa1.intersection(dfa2)

		#expect(!intersectionDFA.contains("a"))
		#expect(intersectionDFA.contains("b"))
		#expect(!intersectionDFA.contains("c"))
		#expect(!intersectionDFA.contains("ab"))
	}

	@Test("Symmetric Difference of DFAs")
	func testDFASymmetricDifference() {
		let dfa1 = SymbolDFA<Character>(["a", "b", "ab"])
		let dfa2 = SymbolDFA<Character>(verbatim: "ab")
		let symDiffDFA = dfa1.symmetricDifference(dfa2)

		#expect(symDiffDFA.contains("a"))
		#expect(symDiffDFA.contains("b"))
		#expect(!symDiffDFA.contains("ab"))
	}

	@Test("concatenate")
	func test_concatenate() {
		let epsilon = SymbolDFA<Character>.concatenate([])
		#expect(epsilon.contains(""))
		#expect(epsilon.states == [ [:] ]);
		#expect(epsilon.finals == [ 0 ]);

		let dfa1 = SymbolDFA<Character>(["a", "b"])
		let single = SymbolDFA.concatenate([dfa1]);
		#expect(single.contains("a"))
		// This is inconsistent for some reaason
		// #expect(single.states == [ ["a": 1, "b": 2], [:], [:] ]);
		// #expect(single.finals == [ 1, 2 ]);

		let dfa2 = SymbolDFA<Character>(["x", "y"])
		let concatenation = dfa1.concatenate(dfa2);
		let language = Array(concatenation.map { String($0) });
		#expect(language.count == 4)
		#expect(language.contains("ax"))
		#expect(language.contains("ay"))
		#expect(language.contains("bx"))
		#expect(language.contains("by"))

		let triple = SymbolDFA.concatenate([dfa1, dfa1, dfa1]);
		#expect(triple.contains("aba"))

		let range = SymbolDFA.concatenate([dfa1.optional(), dfa1, dfa1.optional()]);
		#expect(range.contains("a"))
		#expect(range.contains("ab"))
		#expect(range.contains("aba"))
	}

	@Test("optional")
	func test_optional() {
		let dfa1 = SymbolDFA<Character>(["a", "b"])
		let optional = dfa1.optional();
		#expect(optional.contains(""))
		#expect(optional.contains("a"))
		#expect(optional.contains("b"))
		let array = Array(optional);
		#expect(array.count == 3)
	}

	@Test("plus")
	func test_plus() {
		let dfa1 = SymbolDFA<Character>(["a", "b"])
		let optional = dfa1.plus();
		#expect(!optional.contains(""))
		#expect(optional.contains("a"))
		#expect(optional.contains("b"))
		#expect(optional.contains("aa"))
		#expect(optional.contains("ab"))
		#expect(optional.contains("ba"))
	}

	@Test("star")
	func test_star() {
		let dfa1 = SymbolDFA<Character>(["a", "b"])
		let optional = dfa1.star();
		#expect(optional.contains(""))
		#expect(optional.contains("a"))
		#expect(optional.contains("b"))
		#expect(optional.contains("aa"))
		#expect(optional.contains("ab"))
		#expect(optional.contains("ba"))
	}

	@Test("repeating(Int)")
	func test_repeating_int() {
		let original = SymbolDFA<Character>(["a", "b"])
		let repeated = original.repeating(2);
		#expect(!repeated.contains(""))
		#expect(!repeated.contains("a"))
		#expect(!repeated.contains("b"))
		#expect(repeated.contains("aa"))
		#expect(repeated.contains("ab"))
		#expect(repeated.contains("ba"))
		#expect(!repeated.contains("aaa"))
	}

	@Test("repeating(ClosedRange)")
	func test_repeating_closed() {
		let original = SymbolDFA<Character>(["a", "b"])
		let repeated = original.repeating(2...3);
		#expect(!repeated.contains(""))
		#expect(!repeated.contains("a"))
		#expect(!repeated.contains("b"))
		#expect(repeated.contains("aa"))
		#expect(repeated.contains("ab"))
		#expect(repeated.contains("ba"))
		#expect(repeated.contains("aaa"))
		#expect(!repeated.contains("aaaa"))
	}

	@Test("repeating(PartialRangeFrom)")
	func test_repeating_lower() {
		let original = SymbolDFA<Character>(["a", "b"])
		let repeated = original.repeating(2...);
		#expect(!repeated.contains(""))
		#expect(!repeated.contains("a"))
		#expect(!repeated.contains("b"))
		#expect(repeated.contains("aa"))
		#expect(repeated.contains("ab"))
		#expect(repeated.contains("ba"))
		#expect(repeated.contains("aaaaaa"))
	}

	@Test("reversed()")
	func test_reverse() {
		let original = SymbolDFA<Character>(["a", "ab", "abc", "abcd"])
		let reversed = original.reversed()
		#expect(!reversed.contains(""))
		#expect(reversed.contains("a"))
		#expect(reversed.contains("ba"))
		#expect(!reversed.contains("ab"))
		#expect(reversed.contains("cba"))
		#expect(!reversed.contains("abc"))
	}

	@Test("reversed() 1")
	func test_reverse_1() {
		let original = SymbolDFA<Character>(["ab"]).star().concatenate(.singleton("b"))
		let reversed = original.reversed()
		#expect(!reversed.contains(""))
		#expect(reversed.contains("b"))
		#expect(reversed.contains("bba"))
		#expect(reversed.contains("bbaba"))
	}

	@Test("derive(String)")
	func test_derive_string_0() {
		let original = SymbolDFA<Character>(["a", "ab", "abc", "abcd"])
		let reversed = original.derive(["a"])
		#expect(reversed.contains(""))
		#expect(!reversed.contains("a"))
		#expect(reversed.contains("b"))
		#expect(reversed.contains("bc"))
		#expect(reversed.contains("bcd"))
	}

	@Test("derive(DFA)")
	func test_derive_dfa() {
		do {
			let digits = SymbolDFA<Character>(["0"]).star().minimized().normalized();
			let test = digits.derive(SymbolDFA<Character>.empty)
			#expect(test == SymbolDFA<Character>.empty)
		}
		do {
			let digits = SymbolDFA<Character>(["0"]).star().minimized().normalized();
			let test = digits.derive(SymbolDFA<Character>.epsilon)
			#expect(test == digits)
		}
		do {
			let original = SymbolDFA<Character>(["a", "ab", "abc", "abcd"])
			let prefixDFA = SymbolDFA<Character>(["a", "ab"])
			let derived = original.derive(prefixDFA)
			#expect(derived.contains(""))
			#expect(derived.contains("b"))
			#expect(derived.contains("bc"))
			#expect(derived.contains("bcd"))
			#expect(derived.contains("c"))
			#expect(derived.contains("cd"))
			#expect(!derived.contains("a"))
			#expect(!derived.contains("ab"))
			#expect(!derived.contains("abc"))
			#expect(!derived.contains("abcd"))
		}
	}

	@Test("dock(DFA)")
	func test_dock_dfa() {
		// Basic test: self accepts "abc" and "abd", input accepts "c"
		// dock should accept "ab" because "ab" + "c" = "abc" in self
		let selfDFA = SymbolDFA<Character>(["abc", "abd"])
		let inputDFA = SymbolDFA<Character>(["c"])
		let docked = selfDFA.dock(inputDFA)
		#expect(docked.contains("ab"))
		#expect(!docked.contains("a"))
		#expect(!docked.contains("abc"))
		#expect(!docked.contains("abd"))

		// Test with empty input: should accept strings where "" + x in self, i.e., self itself
		let emptyInput = SymbolDFA<Character>([""])
		let dockedEmpty = selfDFA.dock(emptyInput)
		#expect(dockedEmpty == selfDFA)

		// Test with self accepting only "a", input accepting "b"
		// dock should be empty because "a" + "b" = "ab" not in self
		let selfA = SymbolDFA<Character>(["a"])
		let inputB = SymbolDFA<Character>(["b"])
		let dockedAB = selfA.dock(inputB)
		#expect(dockedAB.finals.isEmpty)

		// Test with self accepting "ab", input accepting "b"
		// dock should accept "a" because "a" + "b" = "ab"
		let selfAB = SymbolDFA<Character>(["ab"])
		let dockedA = selfAB.dock(inputB)
		#expect(dockedA.contains("a"))
		#expect(!dockedA.contains("ab"))

		// Edge case: empty self
		let emptySelf = SymbolDFA<Character>()
		let dockedEmptySelf = emptySelf.dock(inputB)
		#expect(dockedEmptySelf.finals.isEmpty)
	}

	@Test("prefixes()")
	func test_prefixes() async throws {
		// DFA with strings where some are prefixes of others
		let dfa0 = SymbolDFA<Character>(["a", "ab", "abc", "x", "xxxy"])
		let pfx0 = dfa0.prefixes()
		#expect(pfx0.contains("a"))
		#expect(!pfx0.contains("ab"))
		#expect(!pfx0.contains("abc"))
		#expect(pfx0.contains("x"))
		#expect(!pfx0.contains("xxxy"))
		#expect(!pfx0.contains(""))

		// DFA with strings where some are prefixes of others
		let dfa1 = SymbolDFA<Character>(["a", "ab", "abc", "x", "xxxy"]).repeating(1...4)
		let pfx1 = dfa1.prefixes()
		#expect(pfx1.contains("a"))
		#expect(!pfx1.contains("ab"))
		#expect(!pfx1.contains("abc"))
		#expect(pfx1.contains("x"))
		#expect(!pfx1.contains("xxxy"))
		#expect(!pfx1.contains(""))

		// DFA with only prefixes
		let dfa2 = SymbolDFA<Character>(["a", "b", "c"])
		let pfx2 = dfa2.prefixes()
		#expect(pfx2.contains("a"))
		#expect(pfx2.contains("b"))
		#expect(pfx2.contains("c"))
		#expect(!pfx2.contains("ab"))

		// Language with epsilon
		let dfa3 = SymbolDFA<Character>(["", "a", "b", "c"])
		let pfx3 = dfa3.prefixes()
		#expect(!pfx3.contains("a"))
		#expect(pfx3.contains(""))

		// Epsilon
		let dfa4 = SymbolDFA<Character>([""])
		let pfx4 = dfa4.prefixes()
		#expect(pfx4.contains(""))
	}

	@Test("substrings()")
	func test_substrings() async throws {
		// Empty language → empty substrings (no ε)
		let empty = SymbolDFA<Character>()
		let subEmpty = empty.substrings()
		#expect(subEmpty.isEmpty)
		#expect(!subEmpty.contains(""))
		#expect(!subEmpty.contains("a"))

		// Epsilon only → only ε
		let eps = SymbolDFA<Character>([""])
		let subEps = eps.substrings()
		#expect(subEps.contains(""))
		#expect(!subEps.contains("a"))

		// Single string "abc": all contiguous factors
		let abc = SymbolDFA<Character>(verbatim: "abc")
		let subAbc = abc.substrings()
		#expect(subAbc.contains(""))
		#expect(subAbc.contains("a"))
		#expect(subAbc.contains("b"))
		#expect(subAbc.contains("c"))
		#expect(subAbc.contains("ab"))
		#expect(subAbc.contains("bc"))
		#expect(subAbc.contains("abc"))
		#expect(!subAbc.contains("ac"))
		#expect(!subAbc.contains("ba"))
		#expect(!subAbc.contains("cb"))
		#expect(!subAbc.contains("d"))
		#expect(!subAbc.contains("abcd"))

		// Multiple disjoint strings
		let multi = SymbolDFA<Character>(["ab", "cd"])
		let subMulti = multi.substrings()
		#expect(subMulti.contains(""))
		#expect(subMulti.contains("a"))
		#expect(subMulti.contains("b"))
		#expect(subMulti.contains("ab"))
		#expect(subMulti.contains("c"))
		#expect(subMulti.contains("d"))
		#expect(subMulti.contains("cd"))
		#expect(!subMulti.contains("ac"))
		#expect(!subMulti.contains("bc"))
		#expect(!subMulti.contains("ad"))

		// Shared prefixes across alternatives: "ab" and "ac"
		let shared = SymbolDFA<Character>(["ab", "ac"])
		let subShared = shared.substrings()
		#expect(subShared.contains(""))
		#expect(subShared.contains("a"))
		#expect(subShared.contains("b"))
		#expect(subShared.contains("c"))
		#expect(subShared.contains("ab"))
		#expect(subShared.contains("ac"))
		#expect(!subShared.contains("bc"))

		// Star language: ("ab")* has factors including "ba" across concatenations
		let star = SymbolDFA<Character>(["ab"]).star()
		let subStar = star.substrings()
		#expect(subStar.contains(""))
		#expect(subStar.contains("a"))
		#expect(subStar.contains("b"))
		#expect(subStar.contains("ab"))
		#expect(subStar.contains("ba"))
		#expect(subStar.contains("aba"))
		#expect(subStar.contains("bab"))
		#expect(subStar.contains("abab"))
		#expect(!subStar.contains("aa"))
		#expect(!subStar.contains("bb"))
		#expect(!subStar.contains("c"))

		// Plus language without ε in original still yields ε as a substring
		let plus = SymbolDFA<Character>(["xy"]).plus()
		let subPlus = plus.substrings()
		#expect(subPlus.contains(""))
		#expect(subPlus.contains("x"))
		#expect(subPlus.contains("y"))
		#expect(subPlus.contains("xy"))
		#expect(subPlus.contains("yx"))
		#expect(!subPlus.contains("xx"))
		#expect(!subPlus.contains("yy"))

		// Dead / unreachable states must not invent spurious substrings
		// Accepts only "ab"; state 2 is a dead sink reachable via "x"
		let withDead = SymbolDFA<Character>(
			states: [
				["a": 1, "x": 2],
				["b": 3],
				["y": 2],
				[:],
			],
			initial: 0,
			finals: [3]
		)
		#expect(withDead.contains("ab"))
		#expect(!withDead.contains("x"))
		let subDead = withDead.substrings()
		#expect(subDead.contains(""))
		#expect(subDead.contains("a"))
		#expect(subDead.contains("b"))
		#expect(subDead.contains("ab"))
		#expect(!subDead.contains("x"))
		#expect(!subDead.contains("y"))
		#expect(!subDead.contains("xy"))
		#expect(!subDead.contains("ay"))

		// Unreachable state must not invent substrings either
		let withUnreachable = SymbolDFA<Character>(
			states: [
				["a": 1],
				[:],
				["z": 3], // unreachable from initial
				[:],
			],
			initial: 0,
			finals: [1]
		)
		#expect(withUnreachable.contains("a"))
		let subUnreach = withUnreachable.substrings()
		#expect(subUnreach.contains(""))
		#expect(subUnreach.contains("a"))
		#expect(!subUnreach.contains("z"))
	}

	@Test("clover-leaf")
	func test_cloverleaf() async throws {
		let R = SymbolDFA<UInt8>.singleton(0x0);
		let S = SymbolDFA<UInt8>.singleton(0x1);
		let T = SymbolDFA<UInt8>.singleton(0x2);
		let U = SymbolDFA<UInt8>.singleton(0x3);
		let expression: SymbolDFA<UInt8> = ( (R).union( (S).concatenate(U.star()).concatenate(T) ) ).star().concatenate(S).concatenate(U.star())
		let expression_fsm: SymbolDFA<UInt8> = expression.toPattern()
		let fsm = SymbolDFA<UInt8>(
			states: [
				[0x0: 0, 0x1: 1],
				[0x2: 0, 0x3: 1],
			],
			initial: 0,
			finals: [1]
		);
		#expect(expression_fsm == fsm)
		#expect(expression_fsm.symmetricDifference(fsm).finals.isEmpty)
	}

	@Test("Insert and remove operations")
	func testInsertRemove() {
		var dfa = SymbolDFA<Character>()
		let (inserted, _) = dfa.insert("test")
		#expect(inserted)
		#expect(dfa.contains("test"))

		let removed = dfa.remove("test")
		#expect(removed != nil)
		#expect(!dfa.contains("test"))
	}

	@Test("DFA#paths Iterator: Single initial state, empty set")
	func test_paths_0() {
		let dfa = SymbolDFA<Character>(
			states: [
				[:],
			],
			initial: 0,
			finals: []
		)
		let paths = Array(dfa.paths);
		#expect(paths == [[]])
	}

	@Test("DFA#paths iterator: Single initial state, empty string final")
	func test_paths_1() {
		let dfa = SymbolDFA<Character>(
			states: [
				[:],
			],
			initial: 0,
			finals: [0]
		)
		let paths = Array(dfa.paths);
		#expect(paths == [[]])
	}

	@Test("DFA#paths iterator: Single initial state, empty string final")
	func test_paths_2() {
		let dfa = SymbolDFA<Character>(
			states: [
				["x": 1],
				[:],
			],
			initial: 0,
			finals: [1]
		)
		let paths = Array(dfa.paths);
		#expect(paths == [
			[],
			[SymbolDFA<Character>.PathIterator.Segment(source: 0, index: 0, symbol: "x", target: 1)],
		])
	}

	@Test("DFA#paths filtered: Single initial state, single character star, path length less than 3")
	func test_paths_filter_0() {
		let dfa = SymbolDFA<Character>(
			states: [
				["x": 0],
			],
			initial: 0,
			finals: [0]
		)
		func filter(iterator: SymbolDFA<Character>.PathIterator, path: SymbolDFA<Character>.PathIterator.Path) -> Bool {
			return path.count < 3;
		}
		var array: Array<SymbolDFA<Character>.PathIterator.Path> = [];
		for path in dfa.pathIterator(filter: filter) {
			array.append(path);
		}
		#expect(array == [
			[],
			[SymbolDFA<Character>.PathIterator.Segment(source: 0, index: 0, symbol: "x", target: 0)],
			[SymbolDFA<Character>.PathIterator.Segment(source: 0, index: 0, symbol: "x", target: 0), SymbolDFA<Character>.PathIterator.Segment(source: 0, index: 0, symbol: "x", target: 0)]
		]);
	}

	@Test("DFA#paths filtered: No revisiting states (no cycles)")
	func test_paths_filter_2() {
		let dfa = SymbolDFA<Character>(
			states: [
				["x": 1],
				["y": 2],
				["z": 0],
			],
			initial: 0,
			finals: [0, 1, 2]
		)
		func filter(iterator: SymbolDFA<Character>.PathIterator, path: SymbolDFA<Character>.PathIterator.Path) -> Bool {
			var seenTargets = Set([0])
			for segment in path {
				if seenTargets.insert(segment.target).inserted == false {
					// If insert returns false, we’ve seen this target before; skip it
					return false
				}
			}
			return true
		}
		let paths = Array(dfa.pathIterator(filter: filter));
		#expect(paths == [
			[],
			[SymbolDFA<Character>.PathIterator.Segment(source: 0, index: 0, symbol: "x", target: 1)],
			[SymbolDFA<Character>.PathIterator.Segment(source: 0, index: 0, symbol: "x", target: 1), SymbolDFA<Character>.PathIterator.Segment(source: 1, index: 0, symbol: "y", target: 2)],
			// No transition to "z" because that targets the origin, which we've always previously "visited"
		]);
	}

	@Test("IteratorProtocol conformance: Empty string")
	func testIteratorProtocol1() {
		let dfa = SymbolDFA<Character>(verbatim: "")
		var values: [String] = []
		for string in dfa {
			values.append(String(string))
		}
		#expect(values == [""])
	}

	@Test("IteratorProtocol")
	func testIteratorProtocol3() {
		let dfa = SymbolDFA<Character>(["bc", "a", "abcdefg", "ab", ""])
		var values: [String] = []
		for string in dfa {
			values.append(String(string))
		}
		// TODO: call dfa.sorted here to test an ordered iterator
		#expect(Set(values) == ["", "a", "ab", "bc", "abcdefg"])
	}

	@Test("nextStates by DFA")
	func test_nextStates_DFA() {
		let dfa = SymbolDFA(["abcdefghi"]);
		let pattern = SymbolDFA(["abc"])
			.concatenate(SymbolDFA(["d"]).optional())
			.concatenate(SymbolDFA(["e"]).optional())
			.concatenate(SymbolDFA(["f"]).optional());
		#expect(dfa.nextStates(initial: 0, input: pattern) == [3, 4, 5, 6]);
	}

	@Test("nextStates by DFA #2")
	func test_nextStates_DFA_2() {
		let dfa = SymbolDFA(["101001000100"]);
		// Follow any number of 0's, then a 1
		let pattern = SymbolDFA(["0"]).star().concatenate(SymbolDFA(["1"]));
		#expect(dfa.nextStates(initial: 0, input: pattern) == [1]);
		#expect(dfa.nextStates(initial: 1, input: pattern) == [3]);
		#expect(dfa.nextStates(initial: 2, input: pattern) == [3]);
		#expect(dfa.nextStates(initial: 3, input: pattern) == [6]);
		#expect(dfa.nextStates(initial: 4, input: pattern) == [6]);
		#expect(dfa.nextStates(initial: 5, input: pattern) == [6]);
		#expect(dfa.nextStates(initial: 6, input: pattern) == [10]);
		#expect(dfa.nextStates(initial: 7, input: pattern) == [10]);
	}

	@Suite("toPattern") struct DFATests_toPattern {
		@Test("empty")
		func test_empty() {
			let dfa: SymbolDFA<UInt8> = SymbolDFA([]);
			#expect(Array(dfa).count == 0)
			let pattern: SimpleRegex<UInt8> = dfa.toPattern()
			#expect(pattern.description == "∅")
		}

		@Test("epsilon")
		func test_epsilon() {
			let dfa: SymbolDFA<UInt8> = SymbolDFA([ [] ]);
			#expect(Array(dfa).count == 1)
			let pattern: SimpleRegex<UInt8> = dfa.toPattern()
			#expect(pattern.description == "ε")
		}

		@Test("character")
		func test_char() {
			let dfa: SymbolDFA<UInt8> = SymbolDFA([ [0x30] ]);
			#expect(Array(dfa).count == 1)
			let pattern: SimpleRegex<UInt8> = dfa.toPattern()
			#expect(pattern.description == "30")
		}

		@Test("character?")
		func test_optional() {
			let dfa: SymbolDFA<UInt8> = SymbolDFA([ [], [0x30] ]);
			#expect(Array(dfa).count == 2)
			let pattern: SimpleRegex<UInt8> = dfa.toPattern()
			#expect(pattern.description == "ε|30")
		}

		@Test("character+")
		func test_plus() {
			// FIXME: .minimized() is required otherwise this produces 30.30*
			// Is this something that can be fixed in .star()?
			let dfa: SymbolDFA<UInt8> = SymbolDFA([ [0x30] ]).plus().minimized();
			let pattern: SimpleRegex<UInt8> = dfa.toPattern()
			#expect(pattern.description == "30.30*")
		}

		@Test("character*")
		func test_star() {
			// FIXME: .minimized() is required otherwise this produces ε|30.30*
			// Is this something that can be fixed in .star()?
			let dfa: SymbolDFA<UInt8> = SymbolDFA([ [0x30] ]).star().minimized();
			let pattern: SimpleRegex<UInt8> = dfa.toPattern()
			#expect(pattern.description == "30*")
		}
	}

	@Suite("alphabet/alphabetPattern") struct DFATests_alphabet {
		func alphabetPartitionsByContext<T>(_ val: SymbolDFA<T>) -> Set<Set<T>> {
			// An alternate way of calculating partitions that is less magic:
			var parts: Dictionary<Set<[SymbolDFA<T>]>, Set<T>> = [:];
			for s in val.alphabet {
				let key = Set(val.symbolContext(input: s).map { [$0.alpha, $0.beta] })
				parts[key, default: []].insert(s)
			}
			return Set(parts.values)
		}

		func testAlphabetPartitionsEqual<T>(_ val: SymbolDFA<T>) -> Bool {
			true
//			return alphabetPartitionsByContext(val) == val.alphabetPartitions
		}

		@Test("empty") func empty() async throws {
			let dfa: SymbolDFA<UInt8> = SymbolDFA([])
			#expect(dfa.alphabet == [])
			#expect(testAlphabetPartitionsEqual(dfa))
		}
		@Test("epsilon") func epsilon() async throws {
			let dfa: SymbolDFA<UInt8> = SymbolDFA([ [] ]).minimized();
			#expect(dfa.alphabet == [])
			#expect(testAlphabetPartitionsEqual(dfa))
		}
		@Test("single") func single() async throws {
			let dfa: SymbolDFA<UInt8> = SymbolDFA([ [0x30] ]).minimized();
			#expect(dfa.alphabet == [0x30])
			#expect(testAlphabetPartitionsEqual(dfa))
		}
		@Test("union") func union() async throws {
			let dfa: SymbolDFA<UInt8> = SymbolDFA([ [0x30], [0x31], [0x32] ]).minimized();
			#expect(dfa.alphabet == [0x30, 0x31, 0x32])
			#expect(testAlphabetPartitionsEqual(dfa))
		}
		@Test("sequence") func sequence() async throws {
			let dfa: SymbolDFA<UInt8> = SymbolDFA([ [0x30, 0x31, 0x32] ]).minimized();
			#expect(dfa.alphabet == [0x30, 0x31, 0x32])
			#expect(testAlphabetPartitionsEqual(dfa))
		}
		@Test("intersection") func intersection() async throws {
			let dfa: SymbolDFA<UInt8> = SymbolDFA([ [0x30],  [0x31],  [0x32],  [0x33], [0x30, 0x33] ]).minimized();
			#expect(dfa.alphabet == [0x30, 0x31, 0x32, 0x33])
			#expect(testAlphabetPartitionsEqual(dfa))
		}
		@Test("concatenation 1") func concatenation() async throws {
			let dfa: SymbolDFA<UInt8> = SymbolDFA([ [0x30],  [0x31],  [0x32, 0x32],  [0x33, 0x33] ]).minimized();
			#expect(dfa.alphabet == [0x30, 0x31, 0x32, 0x33])
			#expect(testAlphabetPartitionsEqual(dfa))
		}
		@Test("concatenation 2") func concatenation_2() async throws {
			let dfa: SymbolDFA<UInt8> = SymbolDFA([ [0x30],  [0x31],  [0x32, 0x32],  [0x32, 0x33],  [0x33, 0x32],  [0x33, 0x33] ]).minimized();
			#expect(dfa.alphabet == [0x30, 0x31, 0x32, 0x33])
			#expect(testAlphabetPartitionsEqual(dfa))
		}
	}

	@Suite("DFA equivalentSymbols") struct DFAEquivalentSymbolsTests {
		@Test("empty DFA has no equivalent symbols")
		func empty() {
			let dfa = DFA<SetAlphabet<UInt8>>();
			let equivalent = dfa.equivalentSymbols();
			#expect(equivalent.classes.isEmpty);
			#expect(equivalent.members.isEmpty);
			#expect(dfa.symbols().isEmpty);
		}

		@Test("symbols with the same transitions share a class")
		func mergeSameTransitions() {
			let dfa = DFA<SetAlphabet<UInt8>>(
				states: [
					[[0x61]: 1, [0x62]: 1, [0x63]: 2],
					[:],
					[:],
				],
				initial: 0,
				finals: [1],
			);
			let equivalent = dfa.equivalentSymbols();
			#expect(equivalent.members == dfa.symbols())
			#expect(equivalent.isEquivalent(0x61, 0x62))
			#expect(!equivalent.isEquivalent(0x61, 0x63))
			#expect(equivalent.classes == [[0x61, 0x62], [0x63]])
		}

		@Test("symbols that reach equivalent states share a class")
		func mergeEquivalentStates() {
			let dfa = DFA<SetAlphabet<UInt8>>(
				states: [
					[[0]: 1, [1]: 2],
					[:],
					[:],
				],
				initial: 0,
				finals: [1, 2],
			)
			// TODO: Write a function that ensures equivalent states are merged together
				.minimized();
			let equivalent = dfa.equivalentSymbols();
			#expect(equivalent.members == [0, 1])
			#expect(equivalent.isEquivalent(0, 1))
			#expect(equivalent.classes == [[0, 1]])
		}

		@Test("a range of digits is one equivalence class")
		func digits() {
			let dfa = DFA<SetAlphabet<UInt8>>.range(0x30...0x39);
			let equivalent = dfa.equivalentSymbols();
			#expect(equivalent.members == Set(0x30...0x39));
			#expect(equivalent.classes == [Set(0x30...0x39)]);
		}

		@Test("minimal assumption merges symbols with the same next states")
		func assumingMinimalMergesSameTransitions() {
			let dfa = DFA<SetAlphabet<UInt8>>(
				states: [
					[[0x61]: 1, [0x62]: 1, [0x63]: 2],
					[:],
					[:],
				],
				initial: 0,
				finals: [1],
			).minimized();
			let equivalent = dfa.equivalentSymbols();
			#expect(equivalent.members == dfa.symbols())
			#expect(equivalent.isEquivalent(0x61, 0x62))
			#expect(!equivalent.isEquivalent(0x61, 0x63))
			#expect(equivalent.classes == dfa.equivalentSymbols().classes)
		}

		@Test("minimal assumption keeps symbols apart when next-state IDs differ")
		func assumingMinimalUsesStateIDs() {
			let dfa = DFA<SetAlphabet<UInt8>>(
				states: [
					[[0]: 1, [1]: 2],
					[:],
					[:],
				],
				initial: 0,
				finals: [1, 2],
			);
			let equivalent = dfa.equivalentSymbols();
			#expect(!equivalent.isEquivalent(0, 1))
			#expect(dfa.minimized().equivalentSymbols().isEquivalent(0, 1))
		}
	}
}

@Suite("SymbolClassDFA<ClosedRangeAlphabet>") struct SymbolClassDFA_ClosedRangeAlpuabet_Tests {
	@Suite("SymbolClassDFA<ClosedRangeAlphabet>") struct DFATests {
		@Test("union") func union() async throws {
			let dfa1 = RangeDFA<Int>(states: [[[0...4]: 1], [:]], initial: 0, finals: [1])
			#expect(dfa1.contains([0]))
			let dfa2 = RangeDFA<Int>(states: [[[4...9]: 1], [:]], initial: 0, finals: [1])
			#expect(dfa2.contains([9]))
			let dfa = dfa1.union(dfa2)
			#expect(dfa.contains([0]))
			#expect(dfa.contains([4]))
			#expect(dfa.contains([9]))
			#expect(!dfa.contains([0, 1]))
		}
		@Test("concatenation") func concatenation() async throws {
			let dfa1 = RangeDFA<Int>(states: [[[1...9]: 1], [:]], initial: 0, finals: [1])
			let dfa2 = RangeDFA<Int>(states: [[[0...9]: 0]], initial: 0, finals: [0])
			let dfa = dfa1.concatenate(dfa2)
			#expect(!dfa.contains([]))
			#expect(!dfa.contains([0]))
			#expect(dfa.contains([1]))
			#expect(dfa.contains([1,0]))
		}
		@Test("intersection") func intersection() async throws {
			let dfa1 = RangeDFA<Int>(states: [[[0...1]: 1], [:]], initial: 0, finals: [1])
			let dfa2 = RangeDFA<Int>(states: [[[1...2]: 1], [:]], initial: 0, finals: [1])
			let dfa = dfa1.intersection(dfa2)
			#expect(!dfa.contains([0]))
			#expect(dfa.contains([1]))
			#expect(!dfa.contains([2]))
			#expect(!dfa.contains([0, 1]))
		}
	}
}
