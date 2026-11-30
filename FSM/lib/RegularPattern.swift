/// A Regular Grammar that is equatable
/// (i.e. you know if two languages you have built are actually the same)
public protocol RegularPatternBuilder: RegularGrammar, Equatable {
}

public protocol RangePatternBuilder: RegularPatternBuilder
where Symbol: Comparable & BinaryInteger & Hashable, Symbol.Stride: SignedInteger {
	/// Create a pattern that matches any single symbol within the given ClosedRange
	static func range(_ range: ClosedRange<Symbol>) -> Self
}

public protocol SymbolClassPatternBuilder: RegularPatternBuilder where Symbol: Comparable {
	associatedtype SymbolClass
	/// Construct an instance of the pattern that matches any symbol in ``range``
	static func symbol(range: SymbolClass) -> Self
}

/// Indicates that the conforming structure can be exported to a RegularPatternProtocol object
public protocol RegularPattern where Symbol: Hashable {
	/// The type of individual symbols in the sequence, which must be hashable for set-like operations.
	associatedtype Symbol;

	func toPattern<PatternType: RegularPatternBuilder>(as: PatternType.Type?) -> PatternType where PatternType.Symbol == Symbol;

	/// Get exactly symbols used in the pattern
	var alphabet: Set<Symbol> { get }
}

