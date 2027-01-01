/// A Partition is a way of dividing a Language into mutually disjoint subsets
/// Like a language, there might be an infinite number of classes within the Partition,
/// and different algorithms are available for keeping track of which subsets of the language belong to which class.
/// Like a Grammar, you can construct these partitions in various ways, with a trade off between expressivity and complexity.
/// Different implementations also provide different performence concerns.
/// A Partition uniquely describes an equivalence relation.
///
/// `Class` is the set type used for each block: a `Set` of symbols, a `RangeClass`, a DFA of strings, or any other `PartitionClass`.
/// The partition is a `Collection` of those classes, and the classes never overlap.
public struct PartitionSet<Class: Collection & SetAlgebra & Hashable>: Collection, Hashable where Class.Element: Hashable {
	// TODO: ExpressibleByArrayLiteral

	/// One of the elements in this set of disjoint sets
	public typealias Class = Class;

	/// An element of the set, that is an element of this set of disjoint sets
	public typealias Member = Class.Element;

	public private(set) var classes: Set<Class>
	public private(set) var members: Set<Member>

	/// Build a Partition with zero Classes
	public init() {
		self.classes = [];
		self.members = [];
	}

	/// Build a partition from the given classes, refining wherever they overlap.
	/// If a member appears in more than one input class, the overlap is split out so that
	/// members share a class only when they shared every input class they belong to.
	public init(classes: some Collection<Class>) {
		self.init()
		for block in classes {
			self.insert(block)
		}
	}
	/// Determine if any Class contains the given element
	public func contains(_ symbol: Member) -> Bool {
		members.contains(symbol)
	}

	/// Get the class of a given element
	public func siblings(_ symbol: Member) -> Class? {
		classes.first { $0.contains(symbol) }
	}

	/// Test if two elements are in the same Class
	public func isEquivalent(_ a: Member, _ b: Member) -> Bool {
		guard let siblings = siblings(a) else { return false }
		return siblings.contains(b)
	}

	/// Meet of two equivalence relations: classes are split wherever the two partitions disagree.
	public func meet(_ other: Self) -> Self {
		var result = self
		for block in other {
			result.insert(block)
		}
		return result
	}

	/// Insert a class, refining existing classes where they overlap it.
	public mutating func insert(_ newClass: Class) {
		guard !newClass.isEmpty else { return }
		var remainingNewElements = newClass
		let existing = classes
		for part in existing {
			let common = newClass.intersection(part)
			if !common.isEmpty {
				remainingNewElements.subtract(common)
				if part != common {
					classes.remove(part)
					classes.insert(common)
					let rest = part.subtracting(common)
					if !rest.isEmpty {
						classes.insert(rest)
					}
				}
			}
		}
		if !remainingNewElements.isEmpty {
			classes.insert(remainingNewElements)
		}
		members.formUnion(newClass)
	}

	/// Remove every member of the given class from the partition.
	public mutating func remove(_ removed: Class) {
		guard !removed.isEmpty else { return }
		let existing = classes
		for part in existing {
			let common = removed.intersection(part)
			if !common.isEmpty {
				classes.remove(part)
				let rest = part.subtracting(removed)
				if !rest.isEmpty {
					classes.insert(rest)
				}
			}
		}
		members.subtract(removed)
	}

	// MARK: Collection
	public typealias Element = Class;
	public typealias Index = Set<Class>.Index

	public var startIndex: Index { classes.startIndex }
	public var endIndex: Index { classes.endIndex }

	public func index(after i: Index) -> Index { classes.index(after: i) }

	public subscript(position: Index) -> Class { classes[position] }
}

/// Map a set of values to a value
///
/// Works like a Dictionary for the most part, but assignments set a range of values at the same time.
/// This is notable because you can set Dictionary key classes that are infinitely large, as long as you can still find the intersection with the other keys.
public struct PartitionDictionary<Member: Hashable, Value> {
}

/// Keep an ordered list of classes
///
/// Works like a Set for the most part, with an additional comparison operator that orders the classes.
/// Appending or otherwise inserting a value into the Array removes the members from other classes when they already exist.
/// Classes that are emptied by this are removed from the Array.
///
/// I don't know what you would use this for, yet
public struct PartitionArray<Member: Hashable, Value> {
}

/**
Sometimes a Partition might 'forget' that two subsets are in the same partition. It is legal to break apart partitions like this, but this is a weakness.
So in this sense, a Partition implementation where every element is in a different partition is merely Level 0.

Level 0. One partition — the acceptor
Level 1a. Finite number of finite classes
Level 1b. Classifier: Finite number of infinite classes — classify final states into partitions
Level 2. Infinite number of classes... using a homomorphism to map a string to a label, strings with the same label are in the same partition
**/

// An Alphabet is a Partitioning scheme over a AlphabetGrammar
