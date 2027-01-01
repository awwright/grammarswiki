import Testing
// Only test the public interface, no @testable
import FSM

private typealias Partition = PartitionSet<Set<Int>>;

private func expectDisjoint(_ partition: Partition) {
	var seen: Set<Int> = [];
	for block in partition {
		#expect(!block.isEmpty);
		#expect(seen.isDisjoint(with: block));
		seen.formUnion(block);
	}
	#expect(seen == partition.members);
}

@Suite("PartitionSet") struct PartitionSetTests {
	@Suite("init") struct PartitionSetTests_init {
		@Test("empty") func empty() {
			let partition = Partition();
			#expect(partition.classes.isEmpty);
			#expect(partition.members.isEmpty);
			#expect(partition.isEmpty);
		}

		@Test("disjoint classes") func disjointClasses() {
			let partition = Partition(classes: [[1, 2], [3]]);
			#expect(partition.classes == [[1, 2], [3]]);
			#expect(partition.members == [1, 2, 3]);
			#expect(partition.count == 2);
		}

		@Test("overlapping classes are refined") func overlappingClasses() {
			let partition = Partition(classes: [[1, 2, 3], [2, 3, 4]]);
			#expect(partition.classes == [[1], [2, 3], [4]]);
			#expect(partition.members == [1, 2, 3, 4]);
		}

		@Test("empty classes are ignored") func emptyClassesIgnored() {
			let partition = Partition(classes: [[], [1, 2], []]);
			#expect(partition.classes == [[1, 2]]);
			#expect(partition.members == [1, 2]);
		}
	}

	@Suite("insert") struct PartitionSetTests_insert {
		@Test("disjoint class") func disjoint() {
			var partition = Partition(classes: [[1, 2]]);
			partition.insert([3, 4]);
			#expect(partition.classes == [[1, 2], [3, 4]]);
			#expect(partition.members == [1, 2, 3, 4]);
		}

		@Test("overlapping class splits the existing class") func overlap() {
			var partition = Partition(classes: [[1, 2, 3]]);
			partition.insert([3, 4]);
			#expect(partition.classes == [[1, 2], [3], [4]]);
			#expect(partition.members == [1, 2, 3, 4]);
		}

		@Test("subset splits the existing class") func subset() {
			var partition = Partition(classes: [[1, 2, 3]]);
			partition.insert([2]);
			#expect(partition.classes == [[1, 3], [2]]);
			#expect(partition.members == [1, 2, 3]);
		}

		@Test("identical class is unchanged") func identical() {
			var partition = Partition(classes: [[1, 2], [3]]);
			partition.insert([1, 2]);
			#expect(partition.classes == [[1, 2], [3]]);
			#expect(partition.members == [1, 2, 3]);
		}

		@Test("superset adds only the new members") func superset() {
			var partition = Partition(classes: [[1, 2]]);
			partition.insert([1, 2, 3]);
			#expect(partition.classes == [[1, 2], [3]]);
			#expect(partition.members == [1, 2, 3]);
		}

		@Test("empty class is ignored") func empty() {
			var partition = Partition(classes: [[1]]);
			partition.insert([]);
			#expect(partition.classes == [[1]]);
			#expect(partition.members == [1]);
		}
	}

	@Suite("remove") struct PartitionSetTests_remove {
		@Test("whole class") func wholeClass() {
			var partition = Partition(classes: [[1, 2], [3]]);
			partition.remove([1, 2]);
			#expect(partition.classes == [[3]]);
			#expect(partition.members == [3]);
		}

		@Test("partial class leaves the remainder") func partial() {
			var partition = Partition(classes: [[1, 2, 3]]);
			partition.remove([2]);
			#expect(partition.classes == [[1, 3]]);
			#expect(partition.members == [1, 3]);
		}

		@Test("members missing from the partition") func missing() {
			var partition = Partition(classes: [[1, 2]]);
			partition.remove([3]);
			#expect(partition.classes == [[1, 2]]);
			#expect(partition.members == [1, 2]);
		}

		@Test("empty class is ignored") func empty() {
			var partition = Partition(classes: [[1, 2]]);
			partition.remove([]);
			#expect(partition.classes == [[1, 2]]);
			#expect(partition.members == [1, 2]);
		}
	}

	@Suite("lookup") struct PartitionSetTests_lookup {
		@Test("contains") func contains() {
			let partition = Partition(classes: [[1, 2], [3]]);
			#expect(partition.contains(1));
			#expect(partition.contains(3));
			#expect(!partition.contains(4));
		}

		@Test("siblings") func siblings() {
			let partition = Partition(classes: [[1, 2], [3]]);
			#expect(partition.siblings(1) == [1, 2]);
			#expect(partition.siblings(2) == [1, 2]);
			#expect(partition.siblings(3) == [3]);
			#expect(partition.siblings(4) == nil);
		}

		@Test("isEquivalent") func isEquivalent() {
			let partition = Partition(classes: [[1, 2], [3]]);
			#expect(partition.isEquivalent(1, 2));
			#expect(partition.isEquivalent(1, 1));
			#expect(!partition.isEquivalent(1, 3));
			#expect(!partition.isEquivalent(1, 4));
			#expect(!partition.isEquivalent(4, 4));
		}
	}

	@Suite("meet") struct PartitionSetTests_meet {
		@Test("splits where the partitions disagree") func splits() {
			let left = Partition(classes: [[1, 2, 3], [4, 5]]);
			let right = Partition(classes: [[1, 2], [3, 4, 5]]);
			let meet = left.meet(right);
			#expect(meet.classes == [[1, 2], [3], [4, 5]]);
			#expect(meet.members == [1, 2, 3, 4, 5]);
		}

		@Test("empty partition keeps the other classes") func empty() {
			let partition = Partition(classes: [[1, 2], [3]]);
			#expect(partition.meet(Partition()) == partition);
			#expect(Partition().meet(partition) == partition);
		}

		@Test("identical partitions stay the same") func identical() {
			let partition = Partition(classes: [[1, 2], [3]]);
			#expect(partition.meet(partition) == partition);
		}
	}

	@Suite("invariants") struct PartitionSetTests_invariants {
		@Test("classes stay disjoint after refinement") func disjointAfterRefinement() {
			var partition = Partition(classes: [[1, 2, 3], [3, 4]]);
			partition.insert([2, 5]);
			partition.remove([4]);
			expectDisjoint(partition);
			#expect(partition.classes == [[1], [2], [3], [5]]);
		}

		@Test("equal partitions hash equally") func hashable() {
			let left = Partition(classes: [[1, 2], [3]]);
			let right = Partition(classes: [[3], [2, 1]]);
			#expect(left == right);
			#expect(Set([left, right]).count == 1);
		}
	}
}
