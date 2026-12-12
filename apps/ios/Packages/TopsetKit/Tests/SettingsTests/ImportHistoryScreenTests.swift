import Testing

@testable import Settings

@MainActor
@Suite("Import history")
struct ImportHistoryScreenTests {
    @Test("a file's dates read as months, once when they share one")
    func span() {
        #expect(ImportHistoryScreen.span(first: "2024-01-08", last: "2026-12-11") == "Jan 2024 to Dec 2026")
        #expect(ImportHistoryScreen.span(first: "2026-12-01", last: "2026-12-11") == "Dec 2026")
        #expect(ImportHistoryScreen.span(first: "bad", last: "2026-12-11") == "bad to Dec 2026")
    }
}
