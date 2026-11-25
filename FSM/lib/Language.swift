// A Language is a set of strings (usually infinite, possibly requiring compute) where you can determine the membership of some string in the set.
// A Grammar e.g. CFG is in contrast a method of generating strings in a language.

/// All formal grammars use a finite alphabet, so this means essentially any language or grammar
public protocol FiniteAlphabetLanguage {
	associatedtype Alphabet: AlphabetProtocol;
	//var alphabet: Alphabet {get}
	//var memoryComplexity: MemoryComplexity {get};
	//var processingComplexity: Complexity {get};
}

/// A language where membership can be decided in finite time
public protocol DecidableLanguage: FiniteAlphabetLanguage {
	func contains(_ string: Array<Alphabet.Symbol>) -> Bool;
}

/// A Context-Free Language
public protocol CFLanguage: DecidableLanguage {
}

/// Denotes a known upper bound on the resources required to test membership of a string in a language
///
/// Proportional to input length in symbols.
public enum Complexity: Comparable {
	/// Complexity is unrelated to input length
	case constant;
	/// Not greater than O(n) (i.e. input length)
	case linear;
	/// Not greater than O( n log(n) )
	case log_quadratic;
	/// Not greater than O(n^2)
	case quadratic;
	/// Not greater than O(n^3)
	case cubic;
	/// It may not be possible to determine membership
	case infinite;

	// Numbers are definitely not stable, might add support for arbritarily deep nesting of log parameters, might be useful
	// These should be useful for 95% of CFGs
	private var rank: Int {
		switch self {
		case .constant: return 0;
		case .linear: return 1;
		case .log_quadratic: return 2;
		case .quadratic: return 3;
		case .cubic: return 4;
		case .infinite: return 5;
		}
	}

	/// A tighter upper bound precedes a looser one. Equal cases compare equal.
	public static func < (lhs: Self, rhs: Self) -> Bool {
		lhs.rank < rhs.rank;
	}

	public var description: String {
		switch self.rank {
		case 0: "O(1): Constant"
		case 1: "O(log n): Logrimithic"
		case 2: "O(n): Linear"
		case 3: "O(n log n): Log-linear"
		case 4: "O(n²): Quadratic"
		case 5: "O(n³): Cubic"
		default: "(Unknown)"
		}
	}
}
