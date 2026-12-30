/// The most basic grammar: Constructs a language of a single-symbol string; and closed under union.
public protocol SymbolGrammar {
	associatedtype Alphabet: AlphabetProtocol;
	typealias Symbol = Alphabet.Symbol;

	/// Creates a pattern that accepts only a single input with one element of the given symbol
	/// - Parameter element: The symbol to turn into a regular expression
	/// - Returns: A pattern accepting the given symbol
	static func singleton(_ element: Symbol) -> Self
}

/// A grammar that takes the union of any number of SymbolGrammar languages
/// (including zero, to form the empty language)
public protocol AlphabetGrammar: SymbolGrammar {
	/// Creates an empty automaton that accepts no strings
	init();

	/// An instance representing the empty language, which accepts no sequences.
	/// Equivalent to `init()`
	static var empty: Self { get }

	/// Creates a pattern that accepts any single symbol in the given SymbolClass
	/// - Parameter element: The symbol class to turn into a regular expression
	/// - Returns: A pattern accepting any symbol in the given class
	static func range(_ element: Alphabet.SymbolClass) -> Self

	/// Creates a pattern accepting the union of the languages defined by the given patterns.
	/// - Parameter elements: An array of patterns to union with this one.
	/// - Returns: A pattern accepting any sequence accepted by at least one of the input patterns.
	static func union(_ elements: [Self]) -> Self
}

extension AlphabetGrammar {
	/// Default implementation of empty set constructor
	public init(){
		self = Self.union([])
	}

	/// Get set of symbols as a language of single-symbol strings
	static func strings(symbols: Array<Symbol>) -> Self { Self.union(symbols.map { Self.singleton($0) }) }

	/// Convenience function for ``AlphabetGrammar.strings(symbols:)``
	static func strings(_ symbols: Symbol...) -> Self { Self.strings(symbols: symbols) }

	/// Union/alternation
	static func | (lhs: Self, rhs: Self) -> Self { Self.union([lhs, rhs]) }
}

/// Any language closed under kleene star, union, and concatenation
public protocol FiniteGrammar: AlphabetGrammar {
	/// Creates an automaton that matches exactly the given strings
	init(arrayLiteral: Array<Symbol>...)

	/// An instance representing the language that accepts only the empty sequence (epsilon).
	static var epsilon: Self { get }

	/// Creates a pattern accepting the concatenation of the languages defined by the given patterns.
	/// - Parameter elements: An array of patterns to concatenate with this one.
	/// - Returns: A pattern accepting sequences formed by appending sequences from each pattern in order.
	static func concatenate(_ elements: [Self]) -> Self
}

/// Language concatenate (string concatenation of cross-product)
infix operator ++: AdditionPrecedence;

extension FiniteGrammar {
	/// Default implementation of array literal constructor.
	/// This is not likely to be very efficent, but it is generic.
	public init(arrayLiteral: Array<Symbol>...) {
		self = Self.union(arrayLiteral.map { Self.concatenate($0.map { Self.singleton($0) }) })
	}

	/// Concatenation operator
	///
	/// The selection of symbol for operator is fraught because most of these symbols have been used for most different things
	/// String concatenation is slightly different than language concatenation,
	/// I want to suggest the string concatenation of the cross product of any string from ordered pair languages
	static func ++ (lhs: Self, rhs: Self) -> Self { Self.concatenate([lhs, rhs]) }
}

/// A language that can be constructed through a combination of symbol, union, concatenation, and repetition operations.
/// It is very flexible and allows constructing a regular expression of any type from any other conforming type.
///
/// Default implementations for most methods are provided, except for:
/// - static var empty
/// - static var epsilon
/// - static func union
/// - static func concatenate
/// - func optional
/// - func toPattern
public protocol RegularGrammar: AlphabetGrammar, FiniteGrammar {
	/// Returns a pattern to also accept the empty sequence, making it optional.
	/// - Returns: A pattern that accepts either the empty sequence or any sequence this pattern accepts.
	func optional() -> Self

	/// Creates a pattern accepting one or more repetitions of this pattern's language.
	/// - Returns: A pattern equivalent to concatenating this pattern with itself zero or more additional times.
	func plus() -> Self

	/// Creates a pattern accepting zero or more repetitions of this pattern's language (Kleene star).
	/// - Returns: A pattern equivalent to the empty sequence or any finite concatenation of this pattern.
	func star() -> Self

	/// Creates a pattern accepting exactly `count` repetitions of this pattern's language.
	/// - Parameter count: The exact number of repetitions (must be non-negative).
	/// - Returns: A pattern accepting sequences formed by concatenating this pattern `count` times.
	func repeating(_ count: Int) -> Self

	/// Creates a pattern accepting between `range.lowerBound` and `range.upperBound` repetitions.
	/// - Parameter range: A closed range specifying the minimum and maximum repetitions.
	/// - Returns: A pattern accepting sequences formed by concatenating this pattern between `lowerBound` and `upperBound` times.
	func repeating(_ range: ClosedRange<Int>) -> Self

	/// Creates a pattern accepting `range.lowerBound` or more repetitions.
	/// - Parameter range: A range specifying the minimum number of repetitions.
	/// - Returns: A pattern accepting sequences formed by concatenating this pattern at least `lowerBound` times.
	func repeating(_ range: PartialRangeFrom<Int>) -> Self
}

// Default implementations
extension RegularGrammar {
	/// Default implementation of empty
	public static var empty: Self { Self.union([]) }

	/// Default implementation of epsilon
	public static var epsilon: Self { Self.concatenate([]) }

	/// Convenience method to union this pattern with another.
	/// - Parameter other: The pattern to union with.
	/// - Returns: A pattern accepting sequences from either this pattern or `other`.
	public func union(_ other: Self) -> Self {
		Self.union([self, other])
	}

	/// Convenience method to concatenate this pattern with another.
	/// - Parameter other: The pattern to concatenate with.
	/// - Returns: A pattern accepting sequences formed by appending `other`’s sequences to this pattern’s.
	public func concatenate(_ other: Self) -> Self {
		Self.concatenate([self, other])
	}

	/// A default implementation of ``RegularPatternBuilder.optional()``
	/// - Returns: A pattern that unions this pattern with epsilon.
	public func optional() -> Self {
		return Self.epsilon.union(self)
	}

	/// Implements one or more repetitions as this pattern followed by zero or more repetitions.
	/// - Returns: A pattern equivalent to `self{0,1}`.
	public func plus() -> Self {
		return self.concatenate(self.star())
	}

	/// Returns a DFA accepting exactly `count` repetitions of its language.
	public func repeating(_ count: Int) -> Self {
		precondition(count >= 0)
		return Self.concatenate(Array(repeating: self, count: count))
	}

	/// Returns a DFA accepting between `range.lowerBound` and `range.upperBound` repetitions.
	public func repeating(_ range: ClosedRange<Int>) -> Self {
		precondition(range.lowerBound >= 0)
		return Self.concatenate(Array(repeating: self, count: range.lowerBound) + Array(repeating: self.optional(), count: Int(range.upperBound-range.lowerBound)));
	}

	/// Returns a DFA accepting `range.lowerBound` or more repetitions.
	public func repeating(_ range: PartialRangeFrom<Int>) -> Self {
		precondition(range.lowerBound >= 0)
		return Self.concatenate(Array(repeating: self, count: range.lowerBound) + [self.star()])
	}

	// Operator shortcuts

	/// Concatenation operator
	// The selection of symbol for operator is fraught because most of these symbols have been used for most different things
	// String concatenation is slightly different than language concatenation,
	// I want to suggest the string concatenation of the cross product of any string from ordered pair languages
	public static func ++ (lhs: Self, rhs: Self) -> Self {
		return Self.concatenate([lhs, rhs]);
	}

	/// Union/alternation
	// This is another case where the operator is confusing.
	// SQL uses || for string concatenation, but in C it would suggest union.
	// You could also use + to suggest union, but many languages including Swift use it for string concatenation.
	public static func | (lhs: Self, rhs: Self) -> Self {
		return Self.union([lhs, rhs])
	}

	/// Creates a concatenation from the symbols in the given sequence
	/// - Parameter sequence: The range of symbols (e.g., `0..<10`).
	public static func sequence<T: Sequence>(_ sequence: T) -> Self where T.Element == Symbol {
		return Self.concatenate(sequence.map{ Self.singleton($0) });
	}
}

extension RegularGrammar where Alphabet: ClosedRangeAlphabetProtocol {
	/// Creates a pattern that accepts any single symbol in the given ClosedRange
	public static func range(_ range: ClosedRange<Symbol>) -> Self {
		Self.union(Alphabet.alphabet(range: range).map { Self.range($0) });
	}
}

/// Defines how to read a grammar
public protocol GrammarProtocol: FiniteAlphabetLanguage {
	/// The type for non-terminals
	associatedtype Variable;

	/// A type (usually an enum) that can store either a Symbol or a Variable
	associatedtype BodyElement: GrammarProductionBodyElementProtocol where BodyElement.Terminal == Alphabet.SymbolClass, BodyElement.Nonterminal == Variable;

	/// An array of Terms
	associatedtype Production: GrammarProductionProtocol where Production.BodyElement == BodyElement;

	var start: [Variable] { get }
	var productions: [Production] { get }
	// Alternatively
	//var initials: Array<Array<Symbol>> { get }

	init()
	init(start: Variable, productions: [Production])
	init(startSet: [Variable], productions: [Production])
}

/// Production for unrestricted grammars
public protocol GrammarProductionProtocol {
	associatedtype SymbolClass;
	associatedtype Variable;
	associatedtype BodyElement: GrammarProductionBodyElementProtocol where BodyElement.Terminal == SymbolClass, BodyElement.Nonterminal == Variable;

	/// The left-hand side of the production (the "in" side)
	var lhs: [BodyElement] { get };

	/// The right-hand side of the production (the "out" side)
	var rhs: [BodyElement] { get };

	init(lhs: [BodyElement], rhs: [BodyElement])
}

extension GrammarProductionProtocol {
	init(name: Variable, body: [BodyElement]) {
		self.init(lhs: [BodyElement.nonterminal(name)], rhs: body);
	}
	// TODO: Offer an "invert" method that flips lhs <-> rhs, turning a "parse" operation into a "generate" operation and vice-versa
}

/// A protocol for symbols allowed in a sentential form (but not a final string, because it contains a variable/non-terminal)
public protocol GrammarProductionBodyElementProtocol {
	associatedtype Terminal;
	associatedtype Nonterminal;
	static func terminal(_ s: Terminal) -> Self;
	static func nonterminal(_ v: Nonterminal) -> Self;
	var asTerminal: Terminal? { get }
	var asNonterminal: Nonterminal? { get }
}

/// A container for holding a disjoint union of terminal and nonterminal symbols, for use in sentential forms.
///
/// Straightforwardly, it's just a parameterized enum that can store either a Terminal or Nonterminal.
/// It is Hashable, because symbols must be Hashable.
public enum GrammarProductionBodyElement<Terminal: Hashable, Nonterminal: Hashable>: GrammarProductionBodyElementProtocol, Hashable {
	public typealias Terminal = Terminal;
	public typealias Nonterminal = Nonterminal;
	case terminal(Terminal)
	case nonterminal(Nonterminal)

	public var asTerminal: Terminal? { switch self { case .terminal(let s): s; default: Terminal?.none } }
	public var asNonterminal: Nonterminal? { switch self { case .nonterminal(let s): s; default: Nonterminal?.none } }
}

/// Defines a sorting order for the sentential form if its Terminal and Nonterminal types both are
extension GrammarProductionBodyElement: Comparable where Terminal: Comparable, Nonterminal: Comparable {
	public static func < (lhs: GrammarProductionBodyElement, rhs: GrammarProductionBodyElement) -> Bool {
		switch (lhs, rhs) {
			case (.terminal(let l), .terminal(let r)): return l < r;
			case (.nonterminal(let l), .nonterminal(let r)): return l < r;
			case (.terminal, .nonterminal): return true;
			default: return false;
		}
	}
}
