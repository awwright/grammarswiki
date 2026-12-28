/// A protocol for any PDA and its subsets including DPDA and finite automata
public protocol PDAProtocol<Alphabet>: DecidableLanguage {
	associatedtype Key: Hashable;
	associatedtype State: Hashable;
	associatedtype TransitionTarget: Hashable;

	// A PDA has:
	// - A set of states (tracked as Int)
	// - A set of input symbols (tracked as Alphabet)
	// - A set of stack symbols (tracked as Int)
	// - A transition function, tracked as a set of Transitions
	/// A definition for the transition function
	var transitionsSet: Dictionary<Key, Set<AlphabetTable<Alphabet, TransitionTarget>>> {get};
	/// Epsilon transitions that must be performed after an input symbol is consumed
	var transitionsEpsilon: Dictionary<Key, Set<TransitionTarget>> {get};
	// - A start state & stack symbol
	var initialStack: Set<State> {get};
	// - A set of accepting states
	var finals: Set<Int> {get};

	var alphabet: Alphabet {get};

	//var transitionsSet: Set<Transition> { get }
	func getAll(states: Set<Int>, symbol: Alphabet.Symbol) -> Set<Alphabet.Symbol>;
	func getAll(states: Set<Int>, string: any Sequence<Alphabet.Symbol>) -> Set<Alphabet.Symbol>;
}

/// A representation of a pushdown automata.
///
/// Equivalency of two PDAs is incomplete: there might be multiple PDAs that represent the same language, but that are not merged into the same equivalency partition because the equivalence is cannot be proven.
public struct PDA<Alphabet: AlphabetProtocol & Hashable>: PDAProtocol, Hashable {
	public typealias Symbol = Alphabet.Symbol
	public typealias SymbolClass = Alphabet.SymbolClass
	public typealias TransitionTable = AlphabetTable<Alphabet, TransitionTarget>

	public struct Key: Hashable {
		public let state: Int
		public let stack: Int

		public init(state: Int, stack: Int) {
			self.state = state
			self.stack = stack
		}
	}
	public struct State: Hashable {
		public let state: Int
		public let stack: [Int]

		public init(state: Int, stack: [Int]) {
			self.state = state
			self.stack = stack
		}
	}
	public struct TransitionTarget: Hashable {
		public let toState: Int
		public let pushStack: [Int]

		public init(toState: Int, pushStack: [Int]) {
			self.toState = toState
			self.pushStack = pushStack
		}
	}

	// A PDA has:
	// - A set of states (tracked as Int)
	// - A set of input symbols (tracked as Alphabet)
	// - A set of stack symbols (tracked as Int)
	// - A transition function, tracked as a set of Transitions
	/// A definition for the transition function
	public let transitionsSet: Dictionary<Key, Set<TransitionTable>>;
	/// Epsilon transitions that must be performed after an input symbol is consumed
	public let transitionsEpsilon: Dictionary<Key, Set<TransitionTarget>>;
	// - A start state & stack symbol
	/// The initial set of states (including stack symbols)
	/// This must include all epsilon transitions, since they are only recomputed when consuming a symbol
	public let initialStack: Set<State>;
	// - A set of accepting states
	/// States (from the common state) that signals acceptance
	public let finals: Set<Int>;

	public init(
		transitionsSet: Dictionary<Key, Set<TransitionTable>> = [:],
		transitionsEpsilon: Dictionary<Key, Set<TransitionTarget>> = [:],
		initialStack: Set<State> = [],
		finals: Set<Int> = []
	) {
		self.transitionsSet = transitionsSet
		self.transitionsEpsilon = transitionsEpsilon
		self.initialStack = initialStack
		self.finals = finals
	}

	public var alphabet: Alphabet {
		Alphabet(partitions: self.transitionsSet.values.flatMap { $0.flatMap(\.alphabet) })
	}

	public func contains(_ string: Array<Symbol>) -> Bool {
		let input: any Sequence<Symbol> = string
		return contains(input)
	}

	public func contains(_ input: some Sequence<Symbol>) -> Bool {
		var currentState = initialStack;
		for symbol in input {
			let next = currentState.flatMap { state -> [State] in
				guard let stackTop = state.stack.last else { return [] }
				let top = Key(state: state.state, stack: stackTop);
				let tables = self.transitionsSet[top] ?? [];
				return tables.compactMap { table in
					guard let v = table[symbol: symbol] else { return nil }
					return State(state: v.toState, stack: Array(state.stack.dropLast()) + v.pushStack)
				}
			};
			currentState = self.followε(states: Set(next))
		}

		return currentState.contains(where: { self.finals.contains($0.state) });
	}

	/// Get a list of states after following epsilon transitions,
	/// i.e. get a list of all the states equivalent to any of the given
	func followε(states: Set<State>) -> Set<State> {
		var expanded = states;
		var list = Array(states);
		// Iterate over every state in states
		var i = 0;
		while i < list.count {
			let state = list[i];
			if let stackTop = state.stack.last {
				let transitions = self.transitionsEpsilon[Key(state: state.state, stack: stackTop)] ?? [];
				for next in transitions {
					let nextState = State(state: next.toState, stack: Array(state.stack.dropLast()) + next.pushStack)
					if(!expanded.contains(nextState)){
						expanded.insert(nextState);
						list.append(nextState);
					}
				}
			}
			i += 1;
		}
		return expanded;
	}

	public func get(states: Set<Int>, symbol: Symbol) -> [Symbol] {
		// Placeholder implementation: return empty array
		return []
	}

	public func getAll(states: Set<Int>, symbol: Symbol) -> Set<Symbol> {
		return Set<Symbol>(self.get(states: states, symbol: symbol));
	}
	public func getAll(states: Set<Int>, string: any Sequence<Symbol>) -> Set<Symbol> {
		// Placeholder implementation: return empty set
		return Set<Symbol>()
	}

	// If the PDA cannot be represented as a pattern, then this will throw
	public func toPattern<PatternType: SymbolClassPatternBuilder>(as: PatternType.Type? = nil) throws -> PatternType where PatternType.Symbol == Symbol, PatternType.SymbolClass == SymbolClass {
		// Placeholder implementation: throw an error
		throw ABNFExportError(message: "PDA to pattern conversion not implemented")
	}
}

public typealias SymbolPDA<Symbol: Hashable> = PDA<SymbolAlphabet<Symbol>>;
public typealias RangePDA<Symbol: BinaryInteger> = PDA<ClosedRangeAlphabet<Symbol>> where Symbol.Stride: SignedInteger;
