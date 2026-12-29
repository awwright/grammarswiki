// A Language is a set of strings (usually infinite, possibly requiring compute) where you can determine the membership of some string in the set.
// A Grammar e.g. CFG is in contrast a method of generating strings in a language.
// Besides performance and differences in definition, the most notable difference is that strings in a grammar are ordered, but strings in a language are not.

/// All formal grammars use a finite alphabet, so this means essentially any language or grammar
public protocol FiniteAlphabetLanguage {
	/// The type for symbols in the strings of the language of the grammar
	associatedtype Alphabet: AlphabetProtocol;
	//var alphabet: Alphabet {get}
	//var memoryComplexity: MemoryComplexity {get};
	//var processingComplexity: Complexity {get};
}

/// A language where membership can be decided in finite time
public protocol DecidableLanguage: FiniteAlphabetLanguage {
	func contains(_ string: Array<Alphabet.Symbol>) -> Bool;
}

/// An interface to recursively iterate over the productions in a given grammar
public protocol ParserSource: DecidableLanguage where Alphabet: Hashable {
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
