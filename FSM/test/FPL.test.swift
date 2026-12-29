// Tests for FPL (), to see how well this works and models operations on generalized partitioned languages

@testable import FSM
import Testing

private typealias StringFPL = FPL<Character>
private typealias StringAlphabet = StringFPL.Alphabet

private func set(_ strs: String...) -> Set<Array<Character>>{
	Set(strs.map { Array($0) });
}

@Suite() struct FPLTests {
	@Test()
	func test_init() {
		let empty = StringFPL.empty
		#expect(empty.elements.isEmpty)
		#expect(empty.partitions.isEmpty)

		let epsilon = StringFPL.epsilon
		#expect(epsilon.elements == Set([[]]))
	}

	@Test
	func test_init_arrayLiteral() {
		let lang: StringFPL = [ set("ab", "c") ]
		#expect(lang.elements == Set([Array("ab"), Array("c")]))
		#expect(lang.partitions == SetAlphabet(partitions: [ set("ab", "c") ]))
	}

	@Test
	func test_init_elements() {
		let lang = StringFPL(elements: Set([Array("ab"), Array("c")]))
		#expect(lang.elements == Set([Array("ab"), Array("c")]))
		#expect(lang.partitions == SetAlphabet(partitions: [Set([Array("ab"), Array("c")])]))
	}

	@Test
	func test_eq() {
		let a: StringFPL = [ set("a") ]
		let b: StringFPL = [ set("a") ]
		#expect(a == b)

		let c = StringFPL(elements: Set([Array("b")]))
		#expect(a != c)

		let empty = StringFPL.empty
		#expect(empty == StringFPL())
	}

	@Test
	func test_contains_array_symbols() {
		let lang = StringFPL(elements: [Array("ab"), Array("c")])
		#expect(lang.contains(Array("ab")))
		#expect(!lang.contains(Array("d")))

		let empty = StringFPL.empty
		#expect(!empty.contains([]))
	}

	@Test
	func test_contains_sequence_symbols() {
		let lang = StringFPL(elements: [Array("ab"), Array("c")])
		#expect(lang.contains("ab"))
		#expect(lang.contains("c"))
		#expect(!lang.contains("d"))

		let epsilon = StringFPL.epsilon
		#expect(epsilon.contains(""))
		#expect(!epsilon.contains("a"))
	}

	@Test
	func test_union() {
		let a = StringFPL(elements: Set([Array("a")]))
		let b = StringFPL(elements: Set([Array("b")]))
		let union = a.union(b)
		#expect(union.elements == Set([Array("a"), Array("b")]))
	}

	@Test
	func test_intersection() {
		let a = StringFPL(elements: Set([Array("a"), Array("b")]))
		let b = StringFPL(elements: Set([Array("b"), Array("c")]))
		let intersection = a.intersection(b)
		#expect(intersection.elements == Set([Array("b")]))
	}

	@Test
	func test_symmetricDifference() {
		let a = StringFPL(elements: Set([Array("a"), Array("b")]))
		let b = StringFPL(elements: Set([Array("b"), Array("c")]))
		let diff = a.symmetricDifference(b)
		#expect(diff.elements == Set([Array("a"), Array("c")]))
	}

	@Test
	func test_static_union() {
		let a = StringFPL(elements: Set([Array("a")]))
		let b = StringFPL(elements: Set([Array("b")]))
		let union = StringFPL.union([a, b])
		#expect(union.elements == Set([Array("a"), Array("b")]))
	}

	@Test
	func test_static_concatenate() {
		let a = StringFPL(elements: Set([Array("a"), Array("b")]))
		let b = StringFPL(elements: Set([Array("c"), Array("d")]))
		let concat = StringFPL.concatenate([a, b])
		#expect(concat.elements == Set([Array("ac"), Array("ad"), Array("bc"), Array("bd")]))
	}

	@Test
	func test_concatenate_0() {
		let a: StringFPL = []
		let b: StringFPL = []
		let concat = a.concatenate(b)
		#expect(concat.partitions == StringAlphabet(partitions: []));
	}

	@Test
	func test_concatenate_1() {
		let a: StringFPL = [ set("A", "a") ]
		let b: StringFPL = [ set("B", "b") ]
		let concat = a.concatenate(b)
		#expect(concat.partitions == StringAlphabet(partitions: [
			set("AB", "Ab", "aB", "ab"),
		]));
	}

	@Test
	func test_concatenate_1a() {
		let a: StringFPL = [ set("A", "a", "") ]
		let b: StringFPL = [ set("B", "b") ]
		let concat = a.concatenate(b)
		#expect(concat.partitions == StringAlphabet(partitions: [
			set("AB", "Ab", "aB", "ab", "B", "b"),
		]));
	}

	@Test
	func test_concatenate_2() {
		let a: StringFPL = [ set("A", "a"), set("B", "b") ]
		let b: StringFPL = [ set("C", "c") ]
		let concat = a.concatenate(b)
		#expect(concat.partitions == StringAlphabet(partitions: [
			set("AC", "Ac", "aC", "ac"),
			set("BC", "Bc", "bC", "bc"),
		]))
	}

	@Test
	func test_concatenate_4() {
		let a: StringFPL = [ set("A", "a"), set("B", "b") ]
		let b: StringFPL = [ set("C", "c"), set("D", "d") ]
		let concat = a.concatenate(b)
		#expect(concat.partitions == StringAlphabet(partitions: [
			set("AC", "Ac", "aC", "ac"),
			set("AD", "Ad", "aD", "ad"),
			set("BC", "Bc", "bC", "bc"),
			set("BD", "Bd", "bD", "bd"),
		]))
	}

	@Test
	static func test_symbol() {
		let lang = StringFPL.symbol("a".first!)
		#expect(lang.elements == Set([Array("a")]))
	}

	@Test
	static func test_symbol_range() {
		// Since Character not Strideable, but function is same as symbol
		let lang = StringFPL.symbol(range: "a".first!)
		#expect(lang.elements == Set([Array("a")]))
	}

	@Test
	func test_optional() {
		let a: StringFPL = [ set("A", "a"), set("B", "b") ]
		let opt = a.optional()
		#expect(opt.partitions == StringAlphabet(partitions: [
			set("A", "a"),
			set("B", "b"),
			set(""),
		]))
	}

	@Test
	func test_star() {
		// star fatalErrors if non-empty
//		let lang = StringFPL.symbol("a".first!).plus()
//		let starred = lang.star()
//		#expect(starred.contains(""))
//		#expect(starred.contains("a"))
//		#expect(starred.contains("aa"))
//		#expect(starred.contains("aaa"))
	}

	@Test
	func test_plus() {
//		let lang = StringFPL.symbol("a".first!)
//		let plus = lang.plus()
//		#expect(!plus.contains(""))
//		#expect(plus.contains("a"))
//		#expect(plus.contains("aa"))
//		#expect(plus.contains("aaa"))
	}

	@Test
	func test_repeating_int_0() {
		let a: StringFPL = [ set("A", "a") ]
		let concat = a.repeating(0)
		#expect(concat.partitions == StringAlphabet(partitions: [ set("") ]))
	}

	@Test
	func test_repeating_int_1() {
		let a: StringFPL = [ set("A", "a") ]
		let concat = a.repeating(2)
		#expect(concat.partitions == StringAlphabet(partitions: [
			set("AA", "Aa", "aA", "aa"),
		]))
		// TODO: Test ambiguous concatenation, e.g. set("a", "aa")
	}

	@Test
	func test_repeating_int_2() {
		let a: StringFPL = [ set("A", "a"), set("B", "b") ]
		let concat = a.repeating(2)
		#expect(concat.partitions == StringAlphabet(partitions: [
			set("AA", "Aa", "aA", "aa"),
			set("AB", "Ab", "aB", "ab"),
			set("BA", "Ba", "bA", "ba"),
			set("BB", "Bb", "bB", "bb"),
		]))
		// TODO: Test ambiguous concatenation, e.g. set("a", "aa")
	}

	@Test
	func test_repeating_range_1() {
		let a: StringFPL = [ set("A", "a") ]
		let concat = a.repeating(0...2)
		#expect(concat.partitions == StringAlphabet(partitions: [
			set(""),
			set("A", "a"),
			set("AA", "Aa", "aA", "aa"),
		]))
	}

	@Test
	func test_repeating_range_2() {
		let a: StringFPL = [ set("A", "a"), set("B", "b") ]
		let concat = a.repeating(0...2)
		#expect(concat.partitions == StringAlphabet(partitions: [
			set(""),
			set("A", "a"),
			set("B", "b"),
			set("AA", "Aa", "aA", "aa"),
			set("AB", "Ab", "aB", "ab"),
			set("BA", "Ba", "bA", "ba"),
			set("BB", "Bb", "bB", "bb"),
		]))
	}

	@Test
	func test_reversed() {
		let lang = StringFPL(elements: Set([Array("ab"), Array("cd")]))
		let rev = lang.reversed()
		#expect(rev.elements == Set([Array("ba"), Array("dc")]))
	}

	@Test
	func test_derive_string() {
		let lang = StringFPL(elements: Set([Array("abc"), Array("ad")]))
		let derived = lang.derive(Array("a"))
		#expect(derived.elements == Set([Array("bc"), Array("d")]))
	}

	@Test
	func test_derive_language() {
		let lang = StringFPL(elements: Set([Array("abc"), Array("ad"), Array("e")]))
		let prefixes = StringFPL(elements: Set([Array("a"), Array("e")]))
		let derived = lang.derive(prefixes)
		#expect(derived.elements == Set([[], Array("bc"), Array("d")]))
	}

	@Test
	func test_dock() {
		let lang = StringFPL(elements: Set([Array("abc"), Array("dbc")]))
		let suffixes = StringFPL(elements: Set([Array("bc")]))
		let docked = lang.dock(suffixes)
		#expect(docked.elements == Set([Array("a"), Array("d")]))
	}

	@Test
	func test_prefixes() {
		let lang = StringFPL(elements: Set([Array("ab"), Array("a"), Array("abc"), Array("c")]))
		let prefixes = lang.prefixes()
		#expect(prefixes.elements == Set([Array("a"), Array("c")]))
	}

	@Test
	func test_toPattern() {
		let lang = StringFPL.symbol("a".first!).union(StringFPL.symbol("b".first!))
		let pattern = lang.toPattern(as: SymbolDFA<Character>.self)
		#expect(pattern.contains("a"))
		#expect(pattern.contains("b"))
		#expect(!pattern.contains("c"))
	}

	@Test
	func test_insert() {
		var lang = StringFPL(elements: Set([Array("a")]))
		let (inserted, member) = lang.insert(Array("b"))
		#expect(inserted)
		#expect(member == Array("b"))
		#expect(lang.elements == Set([Array("a"), Array("b")]))
	}

	@Test
	func test_remove() {
		var lang = StringFPL(elements: Set([Array("a"), Array("b")]))
		let removed = lang.remove(Array("a"))
		#expect(removed == Array("a"))
		#expect(lang.elements == Set([Array("b")]))
	}

	@Test
	func test_update() {
		var lang = StringFPL(elements: Set([Array("a")]))
		let updated = lang.update(with: Array("b"))
		#expect(updated == nil)
		#expect(lang.elements == Set([Array("a"), Array("b")]))
	}

	@Test
	static func test_minus(){
		let a = StringFPL(elements: Set([Array("a"), Array("b")]))
		let b = StringFPL(elements: Set([Array("b"), Array("c")]))
		let diff = a - b
		#expect(diff.elements == Set([Array("a")]))
	}

	@Test
	static func test_ascii_json(){
		// Find the set of JSON strings
		var json_char_parts: Array<Array<Array<Character>>> = [];
		func uesc(_ c: Int) -> Array<Array<Character>> {
			// TODO: A-F and a-f are equivalent
			if c < 0x10 { [ Array("\\u000" + String(c, radix: 16)) ] }
			else if c < 0x100 { [ Array("\\u00" + String(c, radix: 16)) ] }
			else { [ Array("\\u0" + String(c, radix: 16)) ] }
		}
		func literal(_ c: Int) -> Array<Array<Character>> {
			// Generate a character with ASCII code c
			[ Array(String(UnicodeScalar(UInt8(c)))) ]
		}
		// Comment most of these out for performance reasons
		// This takes several minutes to compute otherwise
		//json_char_parts += (0x00...0x07).map { escaped($0) };
		//json_char_parts += [ set("\\b") + escaped(0x08) ];
		//json_char_parts += [ set("\\t") + escaped(0x09) ];
		//json_char_parts += [ set("\\n") + escaped(0x0A) ];
		//json_char_parts += (0x0B...0x0B).map { escaped($0) };
		//json_char_parts += [ set("\\f") + escaped(0x0C) ];
		//json_char_parts += [ set("\\r") + escaped(0x0D) ];
		//json_char_parts += (0x0E...0x19).map { escaped($0) };
		//json_char_parts += (0x20...0x21).map { literal($0) + escaped($0) };
		//json_char_parts += [ set("\\\"") + escaped(0x22) ]; // double quote
		//json_char_parts += (0x23...0x2E).map { literal($0) + escaped($0) };
		//json_char_parts += [ literal(0x2F) + set("\\/") + escaped(0x2F) ];
		//json_char_parts += (0x30...0x39).map { literal($0) + escaped($0) }; // numbers
		//json_char_parts += (0x3A...0x40).map { literal($0) + escaped($0) }; // symbols
		//json_char_parts += (0x41...0x5A).map { literal($0) + escaped($0) }; // capital letters
		//json_char_parts += (0x5B...0x5B).map { literal($0) + escaped($0) }; // symbols
		//json_char_parts += [ set("\\\"") + escaped(0x5C) ];
		//json_char_parts += (0x5D...0x60).map { literal($0) + escaped($0) }; // symbols
		json_char_parts += (0x61...0x7A).map { literal($0) + uesc($0) }; // lower letters
		//json_char_parts += (0x7B...0x7F).map { literal($0) + escaped($0) }; // symbols
		//print(chars.map { $0.map { String($0) } })
		let json_char: FPL<Character> = StringFPL(partitions: json_char_parts.map { Set($0) });
		let json_seq = json_char.repeating(0...2);
		let json_encodings: Array<Array<Character>> = (0x61...0x7A).flatMap { c in
			[ Array(String(UnicodeScalar(UInt8(c)))), Array("\\u00" + String(c, radix: 16)) ]
		};
		var json_expected: Set<Array<Character>> = [[]];
		json_expected.formUnion(json_encodings);
		for first in json_encodings {
			for second in json_encodings {
				json_expected.insert(first + second);
			}
		}
		#expect(json_seq.elements == json_expected);
		// Next, create a URI encoded version of strings
		var uri_char_parts: Array<Array<Array<Character>>> = [];
		func uriesc(_ c: Int) -> Array<Array<Character>> {
			// TODO: A-F and a-f are equivalent here too
			if c < 0 { fatalError("Int out of range") }
			else if c < 0x10 { [ Array("%0" + String(c, radix: 16)) ] }
			else if c < 0x100 { [ Array("%" + String(c, radix: 16)) ] }
			else { fatalError("Int out of range"); }
		}
		// TODO: There's a lot of characters with no literal encoding here
		//uri_char_parts += (0x00...0x2F).map { uriesc($0) }; // specials/symbols
		//uri_char_parts += (0x30...0x39).map { literal($0) + uriesc($0) }; // numbers
		//uri_char_parts += (0x3A...0x40).map { literal($0) + uriesc($0) }; // symbols
		//uri_char_parts += (0x41...0x5A).map { literal($0) + uriesc($0) }; // capital letters
		//uri_char_parts += (0x5B...0x60).map { literal($0) + uriesc($0) }; // symbols
		uri_char_parts += (0x61...0x7A).map { literal($0) + uriesc($0) }; // lower letters
		//uri_char_parts += (0x7B...0x7F).map { literal($0) + uriesc($0) }; // symbols
		let uri_char: FPL<Character> = StringFPL(partitions: uri_char_parts.map { Set($0) });
		let uri_seq = uri_char.repeating(0...2);
		let uri_encodings: Array<Array<Character>> = (0x61...0x7A).flatMap { c in
			[ Array(String(UnicodeScalar(UInt8(c)))), Array("%" + String(c, radix: 16)) ]
		};
		var uri_expected: Set<Array<Character>> = [[]];
		uri_expected.formUnion(uri_encodings);
		for first in uri_encodings {
			for second in uri_encodings {
				uri_expected.insert(first + second);
			}
		}
		#expect(uri_seq.elements == uri_expected);
	}
}
