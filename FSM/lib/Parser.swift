/// A streaming parser
public struct Parser<Grammar: ParserSource> {
	let grammar: Grammar;
	let start: Array<Variable>;
	var len: Int
	var i: Int = 0
	var expectedVariables: Array<Array<ParseStateItem>>
	var expectedVariablesDict: Array<Dictionary<Variable, Array<ParseStateItem>>>
	var expectedSymbols: Array<Array<ParseStateItem>>
	var completed: Array<Array<ParseStateItem>>

	public typealias Variable = Grammar.Variable;
	public typealias Alphabet = Grammar.Alphabet;
	public typealias BodyElement = GrammarProductionBodyElement<Alphabet.SymbolClass, Variable>;
	public typealias Alternative = Array<BodyElement>;

	/// One alternative of a variable, paired with that variable, as tracked by the parse chart
	public struct Production: Hashable {
		public let name: Variable;
		public let body: Alternative;
		public var rhs: Alternative { body }
	}

	/// A representation of a parse tree for the current CFG.
	public typealias Tree = CFGNamed<Slice, Alphabet>;

	///The production name in a ParseTree is the name of the production combined with substring slice information
	public struct Slice: Hashable, CustomStringConvertible {
		public let name: Variable;
		public let offset: Int;
		public let length: Int;
		public var description: String {
			"\(name)@\(offset)-\(offset+length)"
		}
	}

	public struct ParseStateItem: Hashable, CustomStringConvertible {
		public let production: Production
		/// How many body elements have been parsed (zero through the element count inclusive)
		public let progress: Int
		/// The offset of this production's first symbol from the string's first symbol
		public let offset: Int
		// TODO: Add an `end` property that stores the end position that this item matches, which would replace the `i` argument in Parser.addChart
		// Computed properties
		public var isComplete: Bool { progress == production.body.count }
		public var expecting: BodyElement? { progress < production.body.count ? production.body[progress] : nil }
		func next() -> Self { ParseStateItem(production: production, progress: progress + 1, offset: offset) }
		public var description: String {
			"\(self.production.name) @\(offset) →" + self.production.rhs.enumerated().map { (element_i, element) in
				let c = (self.progress == element_i ? "● " : "")
				let x = switch element {
				case .nonterminal(let x): String(describing: x);
				case .terminal(let x): String(describing: x);
				};
				return  " \(c)\(x)";
			}.joined(separator: "") + (isComplete ? " ■" : "")
		}
	}

	/// Create a parser for the given grammar parsing the empty string
	fileprivate init(grammar: Grammar) {
		self.init(grammar: grammar, len: 0);
	}

	/// Create a parser for the given grammar, parsing a string of the given length.
	///
	/// The string can be provided by calling ``parseSymbol(_:)`` and signaling EOF with `parseSymbol(nil)`
	fileprivate init(grammar: Grammar, len: Int) {
		self.grammar = grammar;
		start = grammar.start;
		self.len = len;
		expectedVariables = Array(repeating: [], count: len + 1);
		expectedVariablesDict = Array(repeating: [:], count: len + 1);
		expectedSymbols = Array(repeating: [], count: len + 1);
		completed = Array(repeating: [], count: len + 1);
		// Seed chart[0] with all productions for the start symbol (dot at 0, origin 0)
		for name in grammar.start {
			for alt in grammar.alternatives(for: name) {
				addChart(i: 0, item: ParseStateItem(production: Production(name: name, body: alt), progress: 0, offset: 0));
			}
		}
	}

	/// Create a parser for the given grammar and parse the given string
	init(grammar: Grammar, string: Array<Alphabet.Symbol>) {
		self.init(grammar: grammar, len: string.count);
		for chr in string {
			parseSymbol(chr);
		}
		// Run the completer after the final symbol has been consumed
		parseSymbol(nil);
	}

	@discardableResult
	mutating func addChart(i: Int, item: ParseStateItem) -> Bool {
		switch item.expecting {
		case .nonterminal(let variable):
			if !expectedVariables[i].contains(item) {
				expectedVariables[i].append(item);
				expectedVariablesDict[i][variable, default: []].append(item);
				return true;
			}
		case .terminal:
			if !expectedSymbols[i].contains(item) {
				expectedSymbols[i].append(item);
				return true;
			}
		case nil:
			if !completed[i].contains(item) {
				completed[i].append(item);
				return true;
			}
		}
		return false;
	}

	mutating func parseSymbol(_ currentSymbol: Alphabet.Symbol?) {
		var added = true;
		var j = 0;
		while added {
			added = false;

			// Predictor
			// Ensure that all variables expected by incomplete items are also added as items.
			j = 0;
			while j < expectedVariables[i].count {
				let item = expectedVariables[i][j];
				guard let expecting = item.expecting, case .nonterminal(let name) = expecting else { fatalError() }
				for alt in grammar.alternatives(for: name) {
					let predicted = ParseStateItem(production: Production(name: name, body: alt), progress: 0, offset: i);
					if addChart(i: i, item: predicted) { added = true; }
				}
				j += 1;
			}

			// Completer
			// If any items were advanced to their final position, that item is complete.
			// Check if that completes any other items, and advance those too.
			// This always includes epsilon items, items with no symbols, those complete immediately.
			j = 0;
			while j < completed[i].count {
				let item = completed[i][j];
				assert(item.isComplete);
				let nt = item.production.name;
				for prevItem in expectedVariablesDict[item.offset][nt, default: []] {
					if let exp = prevItem.expecting,
						case .nonterminal(let name) = exp,
						name == nt {
						let advanced = prevItem.next();
						if addChart(i: i, item: advanced) { added = true; }
					}
				}
				j += 1;
			}

			// Scanner
			// Read the next symbol from the input, and advance any items depending on it.
			// After reading the last symbol in the input, the predictor and completer stage needs to be run one last time,
			// so skip this step in that case.
			if let currentSymbol {
				for item in expectedSymbols[i] {
					if let expecting = item.expecting, case .terminal(let symClass) = expecting {
						if Alphabet.contains(symClass, currentSymbol) {
							let advanced = item.next();
							if addChart(i: i+1, item: advanced) { added = true; }
						}
					}
				}
			}
		}
		i += 1;
	}

	public var isCompleted: Bool {
		// Accept if any completed start item spans the entire input from origin 0
		completed.last!.contains { start.contains($0.production.name) && $0.isComplete && $0.offset == 0 }
	}

	/// Get all of the rules that matches an input to a start symbol
	var rootItems: Array<ParseStateItem> {
		// Accept if any completed start item spans the entire input from origin 0
		completed.last!.filter { start.contains($0.production.name) && $0.isComplete && $0.offset == 0 }
	}

	/// Get the first (highest priority) rule that matches an input to a start symbol
	var rootItem: ParseStateItem? {
		// Accept if any completed start item spans the entire input from origin 0
		completed.last!.first(where: { start.contains($0.production.name) && $0.isComplete && $0.offset == 0 })
	}

	public var allItems: Array<Array<ParseStateItem>> {
		(0...len).map { completed[$0] + expectedVariables[$0] + expectedSymbols[$0] }
	}

	/// Get a grammar that describes exactly the input, in every possible way that the grammar can process the input.
	/// If any rule has multiple alternatives, then the parse is ambiguous.
	public var parseForest: Tree {
		let forestStart = start
			.map { Tree.Variable(name: $0, offset: 0, length: len) }
			.filter { vari in rootItems.contains(where: { vari.name == $0.production.name }) };
		let items = completed.last!.filter { start.contains($0.production.name) && $0.isComplete && $0.offset == 0 };

		// The list of completed items that we need to generate a parse forest for
		// Initially, add rules matching start variables
		var queue: Array<(ParseStateItem, Int)> = items.map { ($0, len) };

		// The generated parse forest
		var forest: Array<Tree.Production> = [];

		var i = 0;
		while i < queue.count {
			let (item, item_end) = queue[i];
			i += 1;
			// Search for all completed items matching the given completed item

			// Iterate through the rules in forestRoot and add the rules that complete it
			// Start at the completed items from the end and work backwards to the start
			// There may be multiple such completions
			var currentItems: Array<(Int, Array<Tree.BodyElement>, Array<(ParseStateItem, Int)>)> = [ (item_end, [], []) ];
			while !currentItems.isEmpty {
				let (inputOffset, sequence, newQueue) = currentItems.removeFirst();
				let j = item.production.body.count - 1 - sequence.count;

				if j < 0 {
					// Only add this if the beginning reaches to the start of the completed sequence being matched
					if inputOffset == item.offset {
						let newProduction = Tree.Production(name: Tree.Variable(name: item.production.name, offset: item.offset, length: item_end-item.offset), body: sequence);
						if !forest.contains(newProduction) {
							forest.append(newProduction);
						}
						newQueue.forEach { tuple in
							if !queue.contains(where: { $0 == tuple }) {
								queue.append(tuple);
							}
						}
					}
					continue;
				}
				let element = item.production.body[j];
				switch element {
				case .terminal(let symbol):
					if inputOffset > 0, expectedSymbols[inputOffset-1].contains(where: { $0.production == item.production && $0.progress == j }) {
						currentItems.append( (inputOffset-1, [.terminal(symbol)]+sequence, newQueue) );
					}
				case .nonterminal(let name):
					// Look for a completed rule by the same name as currentItem
					let previousMatches = completed[inputOffset].filter { $0.production.name == name }
					previousMatches.forEach { previous in
						let length = inputOffset - previous.offset;
						let tuple: (ParseStateItem, Int) = (previous, inputOffset);
						currentItems.append( (previous.offset, [.nonterminal(.init(name: name, offset: previous.offset, length: length))]+sequence, [tuple]+newQueue) );
					}
				}
			}
		}
		// TODO: Ensure that the rules are listed in the same order as the original
		return Tree(startSet: forestStart, productions: forest);
	}

	/// List the symbols
	/// The partitions of the alphabet represent the different branches that the input will send the parser
	public var nextSymbols: Alphabet {
		let symbols: Array<Alphabet.SymbolClass> = expectedSymbols.last!.map {
			guard case .terminal(let symbolClass) = $0.expecting else { fatalError(); }
			return symbolClass;
		}
		return Alphabet(partitions: symbols);
	}

	// TODO: Add a function for getting a tree of the next symbols
}
