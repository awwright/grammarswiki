/// A struct that represents a Context-Free Grammar
public protocol CFGProtocol: GrammarProtocol where Production: CFGProductionProtocol {
}

/// A CFG production must have exactly one variable on the left-hand side
public protocol CFGProductionProtocol: GrammarProductionProtocol {
	var name: Variable {get};
	var body: Array<BodyElement> {get};
	init(name: Variable, body: Array<BodyElement>);
}

public typealias CFG<Alphabet: AlphabetProtocol> = CFGNamed<String, Alphabet>;

/// A CFG where every rule has a name, and most operations produce a CFG with a predictable derivative name
public struct CFGNamed<Variable: Hashable, Alphabet: AlphabetProtocol & Hashable>: FiniteAlphabetLanguage, CFGProtocol, ParserSource, Hashable, ExpressibleByDictionaryLiteral, ExpressibleByArrayLiteral {
	public typealias Symbol = Alphabet.Symbol
	public typealias SymbolClass = Alphabet.SymbolClass
	public typealias Parser = FSM.Parser<Self>;

	public typealias Variable = Variable;
	public typealias BodyElement = GrammarProductionBodyElement<SymbolClass, Variable>;
	/// A sequence of body elements, concatenated together
	public typealias Alternative = Array<BodyElement>;
	/// A rule in the Context-Free Grammar. Multiple rules with the same name
	public struct Production: CFGProductionProtocol, Hashable {
		// TODO: name can be anything as long as it's Equatable and Hashable (usable as a Dictionary key)
		// This would be useful for using Int or tuples as production names, for example, representing parse forests.
		public let name: Variable;
		public let body: Alternative;

		// Generates the equivalent context-sensitive grammar
		public var lhs: Alternative { [.nonterminal(name)] }
		public var rhs: Alternative { body }

		public init(name: Variable, body: Alternative) {
			self.name = name
			self.body = body
		}
		public init(lhs: [BodyElement], rhs: [BodyElement]) {
			precondition(lhs.count == 1)
			self.name = lhs[0].asNonterminal!
			self.body = rhs
		}
		public init<T: GrammarProductionProtocol>(_ from: T) throws where T.Variable == Variable, T.BodyElement == BodyElement {
			precondition(from.lhs.count == 1)
			self.name = from.lhs[0].asNonterminal!
			self.body = from.rhs
		}
		public func reversed() -> Self {
			Self(name: name, body: body.reversed())
		}
		public func mapVariableName<Target>(_ transform: ((Variable) -> Target)) -> CFGNamed<Target, Alphabet>.Production {
			CFGNamed<Target, Alphabet>.Production(name: transform(name), body: body.map { switch $0 { case .nonterminal(let name): return .nonterminal(transform(name)); case .terminal(let symbol): return .terminal(symbol); } })
		}
	}

	/// Set of variable symbols to use as start symbols
	public var start: Array<Variable>

	/// Alternatives of each **defined** rule, keyed by rule name.
	///
	/// - A key mapped to an **empty array** is a defined rule whose language is empty (no strings).
	/// - A **missing** key is an undefined name (a hole / external reference).
	/// - A key mapped to `[[]]` is the epsilon language (one empty production).
	public var rules: Dictionary<Variable, Array<Alternative>>

	/// List of productions, flattened from ``rules``
	public var productions: Array<Production> {
		get {
			var result: [Production] = [];
			var emitted = Set<Variable>();
			for v in start {
				if let alts = rules[v], emitted.insert(v).inserted {
					result.append(contentsOf: alts.map { Production(name: v, body: $0) });
				}
			}
			for (name, alts) in rules {
				if emitted.insert(name).inserted {
					result.append(contentsOf: alts.map { Production(name: name, body: $0) });
				}
			}
			return result;
		}
		set {
			self.rules = Self.makeRules(start: start, productions: newValue);
		}
	}

	private static func makeRules(start: [Variable], productions: [Production]) -> Dictionary<Variable, Array<Alternative>> {
		var rules: Dictionary<Variable, Array<Alternative>> = [:];
		for v in start {
			if rules[v] == nil { rules[v] = []; }
		}
		for p in productions {
			rules[p.name, default: []].append(p.body);
		}
		return rules;
	}

	/// Get the list of used rule names in breadth-first order from the start symbol
	public var ruleNames: Array<Variable> {
		var visited = Set<Variable>()
		var queue = start;
		var referencedNames = [Variable]()
		while let current = queue.first {
			queue.removeFirst()
			if visited.contains(current) { continue }
			visited.insert(current)
			referencedNames.append(current)
			if let alts = rules[current] {
				for alt in alts {
					for symbol in alt {
						if case .nonterminal(let name) = symbol {
							if !visited.contains(name) && !queue.contains(name) {
								queue.append(name);
							}
						}
					}
				}
			}
		}
		let ordering = Dictionary(uniqueKeysWithValues: referencedNames.enumerated().map { ($1, $0) })
		return rules.keys.sorted { (ordering[$0] ?? Int.max) < (ordering[$1] ?? Int.max) }
	}

	/// Get the list of used rule names in depth-first order from the start symbol
	public var ruleNamesDepthFirst: Array<Variable> {
		var visited = Set<Variable>()
		var stack = Array(start.reversed())   // LIFO stack; reverse so first start symbol is processed first
		var referencedNames = [Variable]()
		while let current = stack.popLast() {
			if visited.contains(current) { continue }
			visited.insert(current)
			referencedNames.append(current)
			if let alts = rules[current] {
				// Push in reverse so the leftmost child is popped next (pre-order DFS)
				for alt in alts.reversed() {
					for symbol in alt.reversed() {
						if case .nonterminal(let name) = symbol {
							if !visited.contains(name) && !stack.contains(name) {
								stack.append(name);
							}
						}
					}
				}
			}
		}
		let ordering = Dictionary(uniqueKeysWithValues: referencedNames.enumerated().map { ($1, $0) })
		return rules.keys.sorted { (ordering[$0] ?? Int.max) < (ordering[$1] ?? Int.max) }
	}

	/// Produce the empty language with no defined rules.
	public init() {
		self.start = [];
		self.rules = [:];
	}

	/// Create a context-free grammar with the given rules and starting rule.
	/// The start symbol is always defined; if it has no productions, its language is empty.
	public init(start: Variable, productions: [Production]) {
		self.start = [start];
		self.rules = Self.makeRules(start: self.start, productions: productions);
	}

	/// Create a context-free grammar with the given rules and starting rules.
	/// Every start symbol is defined; missing productions mean the empty language, not an undefined name.
	public init(startSet: [Variable], productions: [Production]) {
		self.start = startSet;
		self.rules = Self.makeRules(start: startSet, productions: productions);
	}

	/// Create a grammar from a dictionary of defined rules. `"S": []` is the empty language for `S`.
	public init(start: Variable, rules: Dictionary<Variable, Array<Alternative>>) {
		self.start = [start];
		var rules = rules;
		if rules[start] == nil { rules[start] = []; }
		self.rules = rules;
	}

	public init(startSet: [Variable], rules: Dictionary<Variable, Array<Alternative>>) {
		self.start = startSet;
		var rules = rules;
		for v in startSet {
			if rules[v] == nil { rules[v] = []; }
		}
		self.rules = rules;
	}

	public typealias Key = Variable
	public typealias Value = Array<Array<BodyElement>>
	public init(dictionaryLiteral elements: (Variable, Array<Array<BodyElement>>)...) {
		if elements.isEmpty { self.start = []; self.rules = [:]; return; }
		self.start = [elements.first!.0];
		var rules: Dictionary<Variable, Array<Alternative>> = [:];
		for (name, alts) in elements {
			rules[name, default: []].append(contentsOf: alts);
		}
		self.rules = rules;
	}

	public typealias ArrayLiteralElement = Production
	public init(arrayLiteral elements: Production...) {
		if elements.isEmpty { self.start = []; self.rules = [:]; return; }
		self.start = [elements.first!.name];
		self.rules = Self.makeRules(start: self.start, productions: elements);
	}

	/// Implements ``ParserSource.alternatives``
	public func alternatives(for variable: Variable) -> [[Element]] {
		rules[variable, default: []]
	}

	/// Recognise (accept or reject) the given string as being in the grammar
	public func contains(_ string: Array<Alphabet.Symbol>) -> Bool {
		Parser(grammar: self, string: string).isCompleted;
	}

	public func parse(_ string: Array<Alphabet.Symbol>) -> Parser {
		Parser(grammar: self, string: string)
	}

	/// Get the language where each string is reversed, back-to-front and front-to-back
	///
	/// Keep in mind this will also change left tail recursion to the right, etc
	public func reversed() -> Self {
		Self(startSet: start, rules: rules.mapValues { alts in alts.map { Array($0.reversed()) } })
	}

	// TODO: Implement a simple forest parser (returns a parse forest)

	/// Computes an upper bound on the possible cardinality of the language
	///
	/// Returns `nil` if the cardinality is infinite.
	/// It may double-count some strings in the language, but reliably determines if a finite cardinality is in fact finite.
	public func maxCardinality() -> Int? {
		// TODO: Add this feature to DFA and RE

		// Build dependency ordering (like toPattern); detect cycles during computation
		var ordering = start;
		var i = 0
		while i < ordering.count {
			let current = ordering[i];
			guard let alts = rules[current], !alts.isEmpty else {
				i += 1;
				continue;
			}
			for alt in alts {
				for sym in alt {
					if case .nonterminal(let name) = sym, !ordering.contains(name) {
						ordering.append(name);
					}
				}
			}
			i += 1;
		}

		// Compute cardinalities bottom-up
		var intermediate: [Variable: Int] = [:];
		for name in ordering.reversed() {
			guard let alts = rules[name], !alts.isEmpty else {
				intermediate[name] = 0;
				continue;
			}
			var total = 0;
			for alt in alts {
				// Start with the multiplicative identity
				var prodCard = 1;
				for elem in alt {
					switch elem {
					case .nonterminal(let nt):
						guard let p = intermediate[nt] else {
							return nil; // cycle
						}
						prodCard *= p;
						if p == 0 { break; }
					case .terminal(let t):
						let c = Alphabet.cardinality(t)!
						prodCard *= c;
						if c == 0 { break; }
					}
					if prodCard == 0 { break }
				}
				total += prodCard;
			}
			intermediate[name] = total;
		}
		return start.reduce(0) { $0 + (intermediate[$1] ?? 0) };
	}

	/// Compute the complexity class of the automaton, measuring the restrictions placed relative to an unrestricted grammar
	///
	/// This will return a number representing the complexity class:
	/// - 0: Unrestricted (Turing-complete)
	/// - 1: Context-sensitive (Linear bounded Turing machine)
	/// - 2: Context-free
	/// - 3: Regular
	/// - 4: Finite
	public func chomskyClass() -> Int {
		// If the CFG has no cycles, then it is finite
		let dict = self.rules;
		var all = Set(self.start);
		var queue = self.start;
		// FIXME: Need to detect and eliminate epsilon-productions and unit productions, which will false-negative a finite grammar
		while let current = queue.popLast() {
			let previous_seen = all;
			if let alts = dict[current] {
				for alt in alts {
					for sym in alt {
						if case .nonterminal(let name) = sym {
							if previous_seen.contains(name) {
								return 2;
							} else {
								queue.append(name)
								all.insert(name)
							}
						}
					}
				}
			}
		}
		return 4;
	}

	/// Upper bound on memory used to test membership, as a function of input length.
	public func memoryRequirements() -> Complexity {
		// TODO: Fill out several tests here that test if the grammar is constant-space, etc, and return the

		// Failing any of the above tests, there is no known way to reduce the memory complexity below cubic
		return .cubic;
	}

	/// Eliminate rules that are never used
	public func eliminateUseless() -> Self {
		var visited = Set<Variable>()
		var queue = start;
		while let current = queue.first {
			queue.removeFirst()
			if visited.contains(current) { continue }
			visited.insert(current)
			if let alts = rules[current] {
				for alt in alts {
					for symbol in alt {
						if case .nonterminal(let name) = symbol {
							if !visited.contains(name) && !queue.contains(name) {
								queue.append(name);
							}
						}
					}
				}
			}
		}
		return Self(startSet: start, rules: rules.filter { visited.contains($0.key) });
	}

	/// This will return an equivalent CFG except for the production of the empty string, if it did before
	public func eliminateEpsilon() -> Self {
		var epsilonRulesQueue: Array<Variable> = [];
		var epsilonRules: Set<Variable> = [];
		var newProductions: [Production] = self.productions;
		newProductions.forEach { if $0.body.isEmpty && epsilonRules.insert($0.name).inserted { epsilonRulesQueue.append($0.name); } }
		while let epsilonRule = epsilonRulesQueue.popLast() {
			// Remove epsilon productions for this rule
			newProductions = newProductions.filter { $0.name != epsilonRule || !$0.body.isEmpty }
			newProductions = newProductions.flatMap {
				var list = [$0];
				for i in (0..<$0.body.count).reversed() {
					if $0.body[i] == .nonterminal(epsilonRule) {
						list.forEach { production in
							// Make a copy of the production without the ith element
							list.append( Production(name: production.name, body: Array(production.body[0..<i]) + Array(production.body[(i+1)...])) );
							// TODO: Does this preserve the disambiguition priority? Consider flipping list[j] and list.last as needed
						}
					}
				}
				// By the end there should be 2^i productions
				return list;
			}
			// Queue any epsilon rules that were newly created as a side effect
			newProductions.forEach { if $0.body.isEmpty && epsilonRules.insert($0.name).inserted { epsilonRulesQueue.append($0.name); } }
		}
		return Self(startSet: start, productions: newProductions);
	}

	/// Substitute productions that are just aliases for another production
	/// This may not work reliably if epsilon productions have not been eliminated!
	public func eliminateUnitProduction() -> Self {
		let dict = self.rules;

		// Collect every variable that appears, in first-appearance order (start symbols first, then LHS then RHS nonterminals)
		var variableOrder: [Variable] = [];
		var seen: Set<Variable> = [];
		for v in start {
			if seen.insert(v).inserted { variableOrder.append(v) }
		}
		for (name, alts) in rules {
			if seen.insert(name).inserted {
				variableOrder.append(name);
			}
			for alt in alts {
				for elem in alt {
					if let nt = elem.asNonterminal, seen.insert(nt).inserted {
						variableOrder.append(nt);
					}
				}
			}
		}

		// For a variable, return the list of reachable variables (including self) in the order
		// their unit edges are discovered when expanding productions in listed order.
		func orderedReachable(_ name: Variable) -> [Variable] {
			var ordered: [Variable] = [];
			var visited: Set<Variable> = [];
			var queue: [Variable] = [name];
			var queued: Set<Variable> = [name];
			while let current = queue.first {
				queue.removeFirst();
				queued.remove(current);
				if visited.contains(current) { continue; }
				visited.insert(current);
				ordered.append(current);
				guard let alts = dict[current] else { continue; }
				for alt in alts {
					if alt.count == 1, let nt = alt[0].asNonterminal {
						if !visited.contains(nt) && !queued.contains(nt) {
							queue.append(nt);
							queued.insert(nt);
						}
					}
				}
			}
			return ordered;
		}

		// For every variable in stable order, attach all non-unit productions from every reachable target,
		// visiting targets in discovery order so that earlier-listed unit alternatives contribute first.
		var newProductions: [Production] = [];
		var dedup: Set<Production> = [];
		for name in variableOrder {
			let reachables = orderedReachable(name);
			for target in reachables {
				guard let targetAlts = dict[target] else { continue; }
				for alt in targetAlts {
					// Skip any unit productions (single nonterminal body)
					if alt.count == 1, alt[0].asNonterminal != nil {
						continue;
					}
					let newProd = Production(name: name, body: alt);
					if dedup.insert(newProd).inserted {
						newProductions.append(newProd);
					}
				}
			}
		}

		return Self(startSet: start, productions: newProductions);
	}

	public func chomskyNormalForm() -> Self {
		fatalError()
	}

	public func greibachNormalForm() -> Self {
		fatalError()
	}

	//public func toPDA() -> SymbolPDA<Symbol> {
	//	fatalError()
	//}

	public func mapVariableName<Target>(_ transform: (Variable) -> Target) -> CFGNamed<Target, Alphabet> {
		var newRules: Dictionary<Target, Array<CFGNamed<Target, Alphabet>.Alternative>> = [:];
		for (name, alts) in rules {
			let mapped = alts.map { alt in alt.map { elem -> CFGNamed<Target, Alphabet>.BodyElement in
				switch elem {
				case .nonterminal(let n): return .nonterminal(transform(n));
				case .terminal(let s): return .terminal(s);
				}
			} };
			newRules[transform(name), default: []].append(contentsOf: mapped);
		}
		return CFGNamed<Target, Alphabet>(startSet: start.map(transform), rules: newRules);
	}
}
