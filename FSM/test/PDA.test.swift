import Testing
@testable import FSM

@Suite("PDA Tests")
struct PDATest {
    @Test("Empty PDA accepts empty string")
    func testEmptyPDA() async throws {
        let pda = SymbolPDA<Character>(
            transitionsSet: [:],
            transitionsEpsilon: [:],
            initialStack: [PDA.State(state: 0, stack: [0])],
            finals: [0]
        )
        #expect(pda.contains(""))
        #expect(!pda.contains("a"))
        #expect(!pda.contains("ab"))
        #expect(pda.alphabet == [])
    }

    @Test("PDA accepts single 'a'")
    func testSingleA() async throws {
        let pda = SymbolPDA<Character>(
            transitionsSet: [
                PDA.Key(state: 0, stack: 0): Set([
                    ["a": PDA.TransitionTarget(toState: 1, pushStack: [0])]
                ])
            ],
            transitionsEpsilon: [:],
            initialStack: [PDA.State(state: 0, stack: [0])],
            finals: [1]
        )
        #expect(pda.contains("a"))
        #expect(!pda.contains(""))
        #expect(!pda.contains("aa"))
        #expect(!pda.contains("b"))
        #expect(pda.alphabet == ["a"])
    }

    @Test("PDA for balanced parentheses (simple case)")
    func testBalancedParenthesesSimple() async throws {
        // PDA for ( and ) , accept () 
        // States: 0 initial, 1 after (, 2 final
        // Stack: [] or [(]
        let pda = SymbolPDA<Character>(
            transitionsSet: [
                PDA.Key(state: 0, stack: 0): Set([
                    ["(": PDA.TransitionTarget(toState: 0, pushStack: [0, 1])],
                ]),
                PDA.Key(state: 0, stack: 1): Set([
                    ["(": PDA.TransitionTarget(toState: 0, pushStack: [1, 1])],
                    [")": PDA.TransitionTarget(toState: 0, pushStack: [])],
                ])
            ],
            transitionsEpsilon: [
                PDA.Key(state: 0, stack: 0): Set([
                    PDA.TransitionTarget(toState: 1, pushStack: [0])
                ])
            ],
            initialStack: [PDA.State(state: 0, stack: [0])],
            finals: [1],
        )
        #expect(pda.contains("()"))
        #expect(pda.contains("(())"))
        #expect(pda.contains("()()"))
        #expect(!pda.contains(""))
        #expect(!pda.contains("("))
        #expect(!pda.contains(")"))
        #expect(!pda.contains(")("))
        #expect(!pda.contains("(("))
        #expect(!pda.contains("))"))
        #expect(pda.alphabet == ["(", ")"])
    }

    @Test("PDA with epsilon transitions")
    func testEpsilonTransitions() async throws {
        // PDA that accepts "" or "a" via epsilon
        let pda = SymbolPDA<Character>(
            transitionsSet: [
                PDA.Key(state: 0, stack: 0): Set([
                    ["a": PDA.TransitionTarget(toState: 1, pushStack: [0])]
                ])
            ],
            transitionsEpsilon: [
                PDA.Key(state: 0, stack: 0): Set([
                    PDA.TransitionTarget(toState: 1, pushStack: [0])
                ])
            ],
            initialStack: [PDA.State(state: 0, stack: [0]), PDA.State(state: 1, stack: [0])],
            finals: [1]
        )
        #expect(pda.contains(""))
        #expect(pda.contains("a"))
        #expect(!pda.contains("aa"))
    }

    @Test("RangePDA with ClosedRangeAlphabet")
    func testRangePDA() async throws {
        // Recognizes a^n b^n where 'a' is any lowercase ASCII letter [0x61...0x7A] and 'b' is any ASCII digit [0x30...0x39] (n >= 1)
        let pda = RangePDA<UInt8>(
            transitionsSet: [
                PDA.Key(state: 0, stack: 0): Set([
                    [[0x61...0x7A]: PDA.TransitionTarget(toState: 0, pushStack: [0, 1])]
                ]),
                PDA.Key(state: 0, stack: 1): Set([
                    [[0x61...0x7A]: PDA.TransitionTarget(toState: 0, pushStack: [1, 1])],
                    [[0x30...0x39]: PDA.TransitionTarget(toState: 1, pushStack: [])]
                ]),
                PDA.Key(state: 1, stack: 1): Set([
                    [[0x30...0x39]: PDA.TransitionTarget(toState: 1, pushStack: [])]
                ])
            ],
            transitionsEpsilon: [
                PDA.Key(state: 1, stack: 0): Set([
                    PDA.TransitionTarget(toState: 2, pushStack: [0])
                ])
            ],
            initialStack: [PDA.State(state: 0, stack: [0])],
            finals: [2]
        )
        #expect(pda.contains(Array("a0".utf8)))
        #expect(pda.contains(Array("az09".utf8)))
        #expect(pda.contains(Array("xyz123".utf8)))
        #expect(!pda.contains(Array("".utf8)))
        #expect(!pda.contains(Array("a".utf8)))
        #expect(!pda.contains(Array("0".utf8)))
        #expect(!pda.contains(Array("ab0".utf8)))
        #expect(!pda.contains(Array("a01".utf8)))
        #expect(!pda.contains(Array("A0".utf8)))
        #expect(pda.alphabet == [[0x30...0x39], [0x61...0x7A]])
    }

    @Test("PDA with SetAlphabet and non-deterministic overlapping symbol classes")
    func testSetAlphabetNondeterministic() async throws {
        // Accepts strings of length 2 where:
        // - path 1: first symbol in {a, b}, second symbol in {x}
        // - path 2: first symbol in {b, c}, second symbol in {y}
        // Symbol 'b' overlaps both tables non-deterministically.
        let pda = PDA<SetAlphabet<Character>>(
            transitionsSet: [
                PDA.Key(state: 0, stack: 0): Set([
                    [["a", "b"]: PDA.TransitionTarget(toState: 1, pushStack: [0])],
                    [["b", "c"]: PDA.TransitionTarget(toState: 2, pushStack: [0])]
                ]),
                PDA.Key(state: 1, stack: 0): Set([
                    [["x"]: PDA.TransitionTarget(toState: 3, pushStack: [0])]
                ]),
                PDA.Key(state: 2, stack: 0): Set([
                    [["y"]: PDA.TransitionTarget(toState: 3, pushStack: [0])]
                ])
            ],
            transitionsEpsilon: [:],
            initialStack: [PDA.State(state: 0, stack: [0])],
            finals: [3]
        )
        #expect(pda.contains("ax"))
        #expect(!pda.contains("ay"))
        #expect(pda.contains("bx"))
        #expect(pda.contains("by"))
        #expect(!pda.contains("cx"))
        #expect(pda.contains("cy"))
        #expect(pda.alphabet == [["a"], ["b"], ["c"], ["x"], ["y"]])
    }

    @Test("PDA conforms to DecidableLanguage")
    func testDecidableLanguage() async throws {
        func check<L: DecidableLanguage>(_ language: L, _ input: [L.Alphabet.Symbol]) -> Bool {
            language.contains(input)
        }
        let pda = RangePDA<UInt8>(
            transitionsSet: [
                PDA.Key(state: 0, stack: 0): Set([
                    [[1...3]: PDA.TransitionTarget(toState: 1, pushStack: [0])]
                ])
            ],
            transitionsEpsilon: [:],
            initialStack: [PDA.State(state: 0, stack: [0])],
            finals: [1]
        )
        #expect(check(pda, [1]))
        #expect(check(pda, [2]))
        #expect(check(pda, [3]))
        #expect(!check(pda, [0]))
        #expect(!check(pda, [4]))
    }
}
