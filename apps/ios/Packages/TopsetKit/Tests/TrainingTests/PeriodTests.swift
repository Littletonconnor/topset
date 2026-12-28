import Testing

@testable import Training

@Suite("Periods")
struct PeriodTests {
    @Test("period names resolve to the fixture's spans")
    func periods() throws {
        let doc = try rawFixture("periods")
        let block: BlockInput = try doc["block"].decode()
        let previous: BlockInput = try doc["previous_block"].decode()
        #expect(!doc["periods"].items.isEmpty)
        for testCase in doc["periods"].items {
            let noBlock = testCase["no_block"] == .bool(true)
            let period: Period = try testCase["period"].decode()
            let span = period.span(
                today: doc["today"].text, block: noBlock ? nil : block, previousBlock: noBlock ? nil : previous)
            try expectMatch(span, testCase["expected"], testCase["period"].description)
        }
    }

    @Test("comparison spans match the fixture")
    func compares() throws {
        let doc = try rawFixture("periods")
        let block: BlockInput = try doc["block"].decode()
        #expect(!doc["compares"].items.isEmpty)
        for testCase in doc["compares"].items {
            let span: Span = try testCase["span"].decode()
            let compareTo: Period.CompareTo = try testCase["compare_to"].decode()
            let compare = Period.compare(span, to: compareTo, block: testCase["no_block"] == .bool(true) ? nil : block)
            try expectMatch(compare, testCase["expected"], "\(span.label) against \(compareTo.rawValue)")
        }
    }

    @Test(
        "a block that starts on a Sunday runs Sunday to Saturday; a resumed one runs from the day it resumed; a stopped one ends that day",
        arguments: ["sunday_start", "resumed", "stopped"])
    func otherStarts(_ name: String) throws {
        let doc = try rawFixture("periods")[name]
        let block: BlockInput = try doc["block"].decode()
        #expect(!doc["periods"].items.isEmpty)
        for testCase in doc["periods"].items {
            let period: Period = try testCase["period"].decode()
            let span = period.span(today: doc["today"].text, block: block, previousBlock: nil)
            try expectMatch(span, testCase["expected"], testCase["period"].description)
        }
        for testCase in doc["compares"].items {
            let span: Span = try testCase["span"].decode()
            let compareTo: Period.CompareTo = try testCase["compare_to"].decode()
            let compare = Period.compare(span, to: compareTo, block: block)
            try expectMatch(compare, testCase["expected"], "\(span.label) against \(compareTo.rawValue)")
        }
    }
}
