import Testing

@testable import DesignSystem

@Suite("Facts with dots between them")
struct DottedTextTests {
    @Test("one line first, then a break between two facts, with no dot at the end of a line")
    func ways() {
        let ways = DottedText.ways("Claude · Dec 14 · version 1")
        #expect(
            ways.dropLast() == [
                "Claude · Dec 14 · version 1", "Claude · Dec 14\nversion 1", "Claude\nDec 14 · version 1",
                "Claude\nDec 14\nversion 1",
            ])
    }

    @Test("a fact too long for a line wraps, and the short one beside it stays whole")
    func long() {
        let ways = DottedText.ways("All cardio with Maya, Priya, Jo and Riley · 6 days left")
        #expect(ways.last == "All cardio with Maya, Priya, Jo and Riley\u{A0}· 6\u{A0}days\u{A0}left")
    }

    @Test("one fact is left alone")
    func alone() { #expect(DottedText.ways("6 days left") == ["6 days left"]) }

    @Test("a long list of facts still has a way that fits, without measuring hundreds")
    func many() { #expect(DottedText.ways("a · b · c · d · e · f · g").count == 2) }

    @Test("a line drawn again reads the ways worked out the first time")
    @MainActor
    func prepared() {
        for line in ["Claude · Dec 14 · version 1", "6 days left", "Claude · Dec 14 · version 1"] {
            #expect(DottedText.prepared(line) == DottedText.ways(line))
        }
    }
}
