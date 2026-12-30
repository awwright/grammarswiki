public protocol RangePatternBuilder: RegularGrammar
where Symbol: Comparable & BinaryInteger & Hashable, Symbol.Stride: SignedInteger {
	/// Create a pattern that matches any single symbol within the given ClosedRange
	static func range(_ range: ClosedRange<Symbol>) -> Self
}

