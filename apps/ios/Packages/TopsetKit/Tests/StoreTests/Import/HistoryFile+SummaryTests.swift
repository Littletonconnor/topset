import HistoryFiles
import Testing

@testable import Store

@Suite("History file summary")
struct HistoryFileSummaryTests {
    @Test("a file's dates read as months, once when they share one")
    func span() {
        #expect(HistoryFile.monthSpan(first: "2024-01-08", last: "2026-12-11") == "Jan 2024 to Dec 2026")
        #expect(HistoryFile.monthSpan(first: "2026-12-01", last: "2026-12-11") == "Dec 2026")
        #expect(HistoryFile.monthSpan(first: "bad", last: "2026-12-11") == "bad to Dec 2026")
    }
}
