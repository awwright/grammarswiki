public protocol RangePatternBuilder: RegularGrammar
where Symbol: Comparable & BinaryInteger & Hashable, Symbol.Stride: SignedInteger {
	/// Create a pattern that matches any single symbol within the given ClosedRange
	static func range(_ range: ClosedRange<Symbol>) -> Self
}

public protocol SymbolClassPatternBuilder: RegularGrammar where Symbol: Comparable {
	associatedtype SymbolClass
	/// Construct an instance of the pattern that matches any symbol in ``range``
	static func symbol(range: SymbolClass) -> Self
}
