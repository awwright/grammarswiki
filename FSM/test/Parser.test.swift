import Testing
@testable import FSM

@Suite("Parser") struct ParserTest {
	typealias Named = CFG<SymbolAlphabet<UInt8>>;
	typealias Indexed = CFGArray<SymbolAlphabet<UInt8>>;

	// a^n b^n, with the start rule at a nonzero index
	static let anbn = Indexed(start: 1, rules: [
		[ [.terminal(0x61)] ],
		[ [], [.nonterminal(0), .nonterminal(1), .terminal(0x62)] ],
	]);

	@Test("CFGArray acceptance")
	func test_array_acceptance() {
		#expect(!Indexed().contains([]))
		#expect(Self.anbn.contains([]))
		#expect(Self.anbn.contains([0x61, 0x62]))
		#expect(Self.anbn.contains([0x61, 0x61, 0x62, 0x62]))
		#expect(!Self.anbn.contains([0x61]))
		#expect(!Self.anbn.contains([0x62, 0x61]))
	}

	@Test("CFGArray and CFGNamed agree")
	func test_agreement() {
		let cases: [(Named, [[UInt8]])] = [
			(CFGTests.parens, [[], [0x5B, 0x5D], [0x5B, 0x5D, 0x5B, 0x5D], [0x5B], [0x5D, 0x5B]]),
			(CFGTests.lwsp, [[], [0x20], [0x0D, 0x0A, 0x09], [0x0D]]),
			(CFGTests.positveNumber, [[], [0x30], [0x31, 0x30]]),
		];
		for (named, inputs) in cases {
			let indexed = Indexed(named);
			for input in inputs {
				let expected = named.parse(input);
				let actual = indexed.parse(input);
				#expect(actual.isCompleted == expected.isCompleted)
				#expect(actual.parseForest.productions.count == expected.parseForest.productions.count)
				#expect(Set(actual.nextSymbols) == Set(expected.nextSymbols))
			}
		}
	}

	@Test("CFGArray parse forest uses array indexes")
	func test_array_forest() {
		typealias Slice = Indexed.Parser.Slice;
		let parser = Self.anbn.parse([0x61, 0x62]);
		let root = Slice(name: 1, offset: 0, length: 2);
		let a = Slice(name: 0, offset: 0, length: 1);
		let inner = Slice(name: 1, offset: 1, length: 0);
		let forest = parser.parseForest;
		#expect(forest.start == [root])
		#expect(forest.rules == [
			root: [ [.nonterminal(a), .nonterminal(inner), .terminal(0x62)] ],
			a: [ [.terminal(0x61)] ],
			inner: [ [] ],
		])
		#expect(parser.allItems[2].contains { $0.production.name == 1 && $0.isComplete && $0.offset == 0 })
	}

	@Test("Undefined variables match nothing")
	func test_undefined() {
		let named: Named = ["S": [ [.nonterminal("missing")] ]];
		#expect(!named.contains([0x61]))

		var indexed = Indexed(start: 0, rules: [ [ [.nonterminal(1)] ] ]);
		indexed.rules.removeLast();
		#expect(!indexed.contains([0x61]))
		indexed.start = [5];
		#expect(!indexed.contains([]))
	}
}
