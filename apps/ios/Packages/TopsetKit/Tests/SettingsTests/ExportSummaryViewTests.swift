import Foundation
import Store
import Testing

@testable import Settings

@MainActor
@Suite("What an export holds")
struct ExportSummaryViewTests {
    let first = Date(timeIntervalSince1970: 1_796_112_000)  // 1 Dec 2026, 08:00 UTC

    @Test("One day shows that day; several show the span")
    func span() {
        let style = Date.FormatStyle.dateTime.month(.abbreviated).day()
        let one = ExportCounter.Summary(range: nil, workouts: 1, sets: 12, first: first, last: first)
        #expect(ExportSummaryView.span(one) == first.formatted(style))
        let later = first.addingTimeInterval(12 * 86_400)
        let many = ExportCounter.Summary(range: nil, workouts: 5, sets: 118, first: first, last: later)
        #expect(ExportSummaryView.span(many) == (first..<later).formatted(.interval.month(.abbreviated).day()))
    }

    @Test("An empty range has no span")
    func empty() {
        #expect(ExportSummaryView.span(.init(range: nil, workouts: 0, sets: 0, first: nil, last: nil)).isEmpty)
    }
}
