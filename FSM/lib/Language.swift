// A Language is a set of strings (usually infinite, possibly requiring compute) where you can determine the membership of some string in the set.
// A Grammar e.g. CFG is in contrast a method of generating strings in a language.
// Besides performance and differences in definition, the most notable difference is that strings in a grammar are ordered, but strings in a language are not.
// In contrast to <Grammar.swift>, which sets a lower bound on supported complexity,
// these define upper bounds on how complicated the struct is.
// e.g. a DecidableLanguage is guaranteed to be not more complicated than the Decidable languages.
// The further down this list you go, the more guarantees you get.

// TODO: Make this `FiniteSymbolLanguage` maybe, so it doesn't sound too similar to ``AlphabetLanguage`` below
/// All formal grammars use a finite alphabet, so this means essentially any language or grammar
public protocol FiniteAlphabetLanguage {
	/// The type for symbols in the strings of the language of the grammar
	associatedtype Alphabet: AlphabetProtocol;
	//var alphabet: Alphabet {get}

	// TODO: If PartitionSet becomes a protocol, then this signature will look like
	// e.g. func equivalentSymbols<T: PartitionProtocol>() -> T where T.Member==Symbol
	//func symbols() -> Alphabet.SymbolClass where SymbolClass: SetAlgebra

	//var memoryComplexity: MemoryComplexity {get};
	//var processingComplexity: Complexity {get};
}

/// A language where membership can be decided in finite time
public protocol DecidableLanguage: FiniteAlphabetLanguage {
	func contains(_ string: Array<Alphabet.Symbol>) -> Bool;
}

/// A Context-Free Language and various ways you can read it
public protocol AlgebraicLanguage: DecidableLanguage {
}

/// A regular language and various ways you can read it
public protocol RegularLanguage: AlgebraicLanguage {
	// Group symbols into classes that guarantee the symbols are equivalent.
	// Symbols in the same class are equivalent, but not every symbol class is distinct.
	//func equivalentSymbols() -> PartitionSet<Alphabet.SymbolClass> where SymbolClass: Collection & SetAlgebra & Hashable
}

/// A language whose set of strings is finite
///
/// Conforming to this protocol means you can iterate the list of strings in a way guaranteed to terminate.
public protocol FiniteLanguage: RegularLanguage {
	//var count: Int {get}
}

/// A language whose strings are exactly one symbol
///
/// Conforming to this protocol means you can iterate over the list of strings as a symbol directly
/// i.e. each string has a unique mapping to a symbol in its alphabet
public protocol AlphabetLanguage: FiniteLanguage {
}

// In this section, we define different ways of efficently accessing a data type
// since there might be multiple ways to efficently read e.g. a Context-Free Language, depending on how it's defined

/// An interface to recursively iterate over the productions in a given grammar
///
/// A ParserSource is a Context-Free (Algebraic) language with a particular optimization.
/// Although you could implement this on any CFL (e.g. PDA), that doesn't mean it's a good idea to.
public protocol ParserSource: AlgebraicLanguage where Alphabet: Hashable {
	associatedtype Variable: Hashable
	typealias Element = GrammarProductionBodyElement<Alphabet.SymbolClass, Variable>
	var start: [Variable] { get }
	func alternatives(for variable: Variable) -> [[Element]]
}

extension ParserSource {
	/// Recognise (accept or reject) the given string as being in the grammar
	public func contains(_ string: Array<Alphabet.Symbol>) -> Bool {
		Parser(grammar: self, string: string).isCompleted;
	}

	public func parse(_ string: Array<Alphabet.Symbol>) -> Parser<Self> {
		Parser(grammar: self, string: string)
	}
}

extension ParserSource {
	/// Convert the grammar to a regular pattern, if possible
	public func toPattern<PatternType: RegularGrammar>(as: PatternType.Type? = nil) throws -> PatternType where PatternType.Alphabet.SymbolClass == Alphabet.SymbolClass {
		try toPattern(rules: start);
	}

	/// Convert the given rules in the grammar to a regular pattern, if possible
	///
	/// Throws an error if no such pattern exists
	public func toPattern<PatternType: RegularGrammar>(as: PatternType.Type? = nil, rules: Array<Variable>) throws -> PatternType where PatternType.Alphabet.SymbolClass == Alphabet.SymbolClass {
		/// First, get a list of the rules to build patterns for
		var ordering = rules;
		var i = 0;
		while i < ordering.count {
			let current = ordering[i];
			let prods = alternatives(for: current);
			if prods.isEmpty {
				i += 1;
				continue;
			}
			for prod in prods {
				for sym in prod {
					if case .nonterminal(let name) = sym, !ordering.contains(name) {
						ordering.append(name);
					}
				}
			}
			i += 1;
		}

		var graph: Dictionary<Variable, Array<Variable>> = [:];
		var reverse: Dictionary<Variable, Array<Variable>> = [:];
		for name in ordering {
			graph[name] = [];
			reverse[name] = [];
		}
		for name in ordering {
			for prod in alternatives(for: name) {
				for case .nonterminal(let target) in prod {
					graph[name, default: []].append(target);
					reverse[target, default: []].append(name);
				}
			}
		}

		var visited: Set<Variable> = [];
		var finishOrder: Array<Variable> = [];
		func visit(_ name: Variable) {
			if visited.insert(name).inserted == false { return }
			for target in graph[name] ?? [] {
				visit(target);
			}
			finishOrder.append(name);
		}
		for name in ordering {
			visit(name);
		}

		visited = [];
		var components: Array<Array<Variable>> = [];
		func assign(_ name: Variable, _ component: inout Array<Variable>) {
			if visited.insert(name).inserted == false { return }
			component.append(name);
			for target in reverse[name] ?? [] {
				assign(target, &component);
			}
		}
		for name in finishOrder.reversed() {
			if visited.contains(name) { continue }
			var component: Array<Variable> = [];
			assign(name, &component);
			components.append(component);
		}

		var intermediate: Dictionary<Variable, PatternType> = [:];
		for component in components.reversed() {
			let members = Set(component);
			let recursive = component.count > 1 || component.contains { name in
				alternatives(for: name).contains { prod in prod.contains { $0.asNonterminal == name } };
			};
			if recursive {
				try solveRegularComponent(component, members: members, intermediate: &intermediate);
			} else {
				let name = component[0];
				intermediate[name] = try pattern(for: name, intermediate: intermediate);
			}
		}

		return PatternType.union(try rules.map {
			guard let result = intermediate[$0] else {
				throw ABNFExportError(message: "No rule named \($0)");
			}
			return result;
		});
	}

	private func pattern<PatternType: RegularGrammar>(
		for name: Variable,
		intermediate: Dictionary<Variable, PatternType>
	) throws -> PatternType where PatternType.Alphabet.SymbolClass == Alphabet.SymbolClass {
		let prods = alternatives(for: name);
		if prods.isEmpty {
			return PatternType.empty;
		}
		var alts: Array<PatternType> = [];
		for prod in prods {
			alts.append(try concatenate(prod, intermediate: intermediate));
		}
		return PatternType.union(alts);
	}

	private func concatenate<PatternType: RegularGrammar>(
		_ body: Array<Element>,
		intermediate: Dictionary<Variable, PatternType>
	) throws -> PatternType where PatternType.Alphabet.SymbolClass == Alphabet.SymbolClass {
		if body.isEmpty {
			return PatternType.epsilon;
		}
		let parts: Array<PatternType> = try body.map { elem in
			switch elem {
				case .nonterminal(let nt):
					guard let p = intermediate[nt] else {
						throw ABNFExportError(message: "Cyclic nonterminal \(nt) found");
					}
					return p;
				case .terminal(let t):
					return PatternType.range(t);
			}
		};
		return PatternType.concatenate(parts);
	}

	/// Solve one recursive strongly connected component as a regular grammar.
	///
	/// Every production in the component must be uniformly left-linear or uniformly right-linear. Nonterminals outside the component are already converted patterns.
	private func solveRegularComponent<PatternType: RegularGrammar>(
		_ component: Array<Variable>,
		members: Set<Variable>,
		intermediate: inout Dictionary<Variable, PatternType>
	) throws where PatternType.Alphabet.SymbolClass == Alphabet.SymbolClass {
		var rightLinear = true;
		var leftLinear = true;
		for name in component {
			for prod in alternatives(for: name) {
				let positions = prod.indices.filter { index in
					if let nt = prod[index].asNonterminal { return members.contains(nt) }
					return false;
				};
				if positions.count > 1 {
					rightLinear = false;
					leftLinear = false;
				} else if let position = positions.first {
					if position != prod.count - 1 { rightLinear = false }
					if position != 0 { leftLinear = false }
				}
			}
		}
		if rightLinear {
			try solveRightLinear(component, members: members, intermediate: &intermediate);
		} else if leftLinear {
			try solveLeftLinear(component, members: members, intermediate: &intermediate);
		} else {
			throw ABNFExportError(message: "Cyclic nonterminal \(component[0]) found");
		}
	}

	private func solveRightLinear<PatternType: RegularGrammar>(
		_ component: Array<Variable>,
		members: Set<Variable>,
		intermediate: inout Dictionary<Variable, PatternType>
	) throws where PatternType.Alphabet.SymbolClass == Alphabet.SymbolClass {
		let accept = -1;
		let stateOf = Dictionary(uniqueKeysWithValues: component.enumerated().map { ($1, $0) });
		var base: Dictionary<Int, Dictionary<Int, PatternType>> = [:];
		for name in component {
			guard let from = stateOf[name] else { continue }
			for prod in alternatives(for: name) {
				if let last = prod.last?.asNonterminal, members.contains(last), let to = stateOf[last] {
					let prefix = try concatenate(Array(prod.dropLast()), intermediate: intermediate);
					Self.addEdge(&base, from, to, prefix);
				} else {
					Self.addEdge(&base, from, accept, try concatenate(prod, intermediate: intermediate));
				}
			}
		}
		for name in component {
			guard let from = stateOf[name] else { continue }
			var edges = base;
			let startState = -2;
			Self.addEdge(&edges, startState, from, PatternType.epsilon);
			for state in component.indices {
				Self.eliminate(state, edges: &edges);
			}
			intermediate[name] = edges[startState]?[accept] ?? PatternType.empty;
		}
	}

	private func solveLeftLinear<PatternType: RegularGrammar>(
		_ component: Array<Variable>,
		members: Set<Variable>,
		intermediate: inout Dictionary<Variable, PatternType>
	) throws where PatternType.Alphabet.SymbolClass == Alphabet.SymbolClass {
		let initial = -1;
		let stateOf = Dictionary(uniqueKeysWithValues: component.enumerated().map { ($1, $0) });
		var base: Dictionary<Int, Dictionary<Int, PatternType>> = [:];
		for name in component {
			guard let to = stateOf[name] else { continue }
			for prod in alternatives(for: name) {
				if let first = prod.first?.asNonterminal, members.contains(first), let from = stateOf[first] {
					let suffix = try concatenate(Array(prod.dropFirst()), intermediate: intermediate);
					Self.addEdge(&base, from, to, suffix);
				} else {
					Self.addEdge(&base, initial, to, try concatenate(prod, intermediate: intermediate));
				}
			}
		}
		for name in component {
			guard let target = stateOf[name] else { continue }
			var edges = base;
			for state in component.indices where state != target {
				Self.eliminate(state, edges: &edges);
			}
			if let loop = edges[target]?[target] {
				let prefix = edges[initial]?[target] ?? PatternType.empty;
				intermediate[name] = PatternType.concatenate([prefix, loop.star()]);
			} else {
				intermediate[name] = edges[initial]?[target] ?? PatternType.empty;
			}
		}
	}

	private static func addEdge<PatternType: RegularGrammar>(
		_ edges: inout Dictionary<Int, Dictionary<Int, PatternType>>,
		_ from: Int,
		_ to: Int,
		_ label: PatternType
	) {
		if let existing = edges[from]?[to] {
			edges[from]![to] = PatternType.union([existing, label]);
		} else {
			edges[from, default: [:]][to] = label;
		}
	}

	private static func eliminate<PatternType: RegularGrammar>(
		_ state: Int,
		edges: inout Dictionary<Int, Dictionary<Int, PatternType>>
	) {
		let loop = edges[state]?[state] ?? PatternType.empty;
		let loopStar = loop.star();
		let incoming = edges.compactMap { from, targets in targets[state] == nil || from == state ? nil : from };
		let outgoing = (edges[state] ?? [:]).filter { $0.key != state };
		for from in incoming {
			guard let prefix = edges[from]?[state] else { continue }
			for (to, suffix) in outgoing {
				addEdge(&edges, from, to, PatternType.concatenate([prefix, loopStar, suffix]));
			}
			edges[from]?[state] = nil;
		}
		edges[state] = nil;
		for from in Array(edges.keys) {
			edges[from]?[state] = nil;
		}
	}
}

/// Denotes a known upper bound on the resources required to test membership of a string in a language
///
/// Proportional to input length in symbols.
public enum Complexity: Comparable, CaseIterable, Hashable {
	/// Complexity is unrelated to input length
	case constant;
	/// Not greater than O(log n)
	/// (usually describes maximum memory usage)
	case log;
	/// Not greater than O(n) (i.e. input length)
	case linear;
	/// Not greater than O( n log(n) )
	case log_quadratic;
	/// Not greater than O(n^2)
	case quadratic;
	/// Not greater than O(n^3)
	case cubic;
	/// The algorithm is guaranteed to end... at what cost?
	case finite;
	/// It may not be possible to determine membership
	case infinite;

	public var description: String {
		switch self.self {
		case .constant: "O(1): Constant"
		case .log: "O(log n): Logrimithic"
		case .linear: "O(n): Linear"
		case .log_quadratic: "O(n log n): Log-linear"
		case .quadratic: "O(n²): Quadratic"
		case .cubic: "O(n³): Cubic"
		case .finite: "f(n)"
		case .infinite: "Infinite/nonhalting"
		}
	}
}
