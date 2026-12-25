import DesignSystem
import Foundation
import Store
import Testing

@testable import Logging
@testable import Training

@Suite("Run summary words")
struct RunSummaryWordsTests {
    let words = RunSummaryWords(exerciseID: RunExercises.walk, unit: .mi)

    @Test("a figure even with the usual has no arrow and is not better")
    func even() {
        for (kind, change) in [(RunReview.Change.Kind.pace, 0.4), (.distance, 10), (.distance, -10), (.heartRate, 0)] {
            let verdict = words.verdict(.init(kind: kind, change: change))
            #expect(verdict == .init(text: "No change", symbol: nil, better: false))
        }
    }

    @Test("the arrow points the way the number moved")
    func arrows() {
        #expect(
            words.verdict(.init(kind: .pace, change: 14))
                == .init(text: "14 s faster", symbol: "arrow.up", better: true))
        #expect(
            words.verdict(.init(kind: .pace, change: -376))
                == .init(text: "6:16 slower", symbol: "arrow.down", better: false))
        #expect(
            words.verdict(.init(kind: .heartRate, change: 4))
                == .init(text: "4 bpm lower", symbol: "arrow.down", better: true))
        #expect(
            words.verdict(.init(kind: .heartRate, change: -4))
                == .init(text: "4 bpm higher", symbol: "arrow.up", better: false))
    }

    @Test("a rower compares its 500 m time and meters, a ride only its distance")
    func cardio() throws {
        let earlier = [(metres: 4000.0, seconds: 1200.0), (metres: 4000.0, seconds: 1200.0)]
        let review = try #require(CardioReview(metres: 4100, seconds: 1200, earlier: earlier))
        let row = RunSummaryWords(exerciseID: "rowing-machine", unit: .mi)
        #expect(row.title == "Rower" && row.againstUsual == "Against your last rows")
        #expect(row.rows(review).map(\.label) == ["500 m time", "Distance"])
        #expect(row.rows(review).map(\.verdict.text) == ["4 s faster", "100 m further"])
        #expect(RunSummaryWords(exerciseID: "stationary-bike", unit: .mi).rows(review).map(\.label) == ["Distance"])
    }

    @Test("records come first, and the longest in a while shows only without one")
    func highlights() {
        var review = RunReview(
            run: RunInput(localDate: "2026-12-21", metres: 1000, seconds: 900, splits: []), bpm: nil, earlier: [],
            unit: .mi)
        #expect(words.highlights(review).isEmpty)
        review.longestSince = "2026-10-04"
        #expect(words.highlights(review).map(\.isRecord) == [false])
        review.bests = [.mostWeek(metres: 1609.344), .longest(metres: 1000)]
        #expect(words.highlights(review).map(\.title) == ["Most miles in a week", "Longest walk yet"])
    }

    @Test("the longest in a while names the year once it is nearly a year back")
    func longAgo() throws {
        let now = try #require(LocalDate.date(from: "2026-12-25"))
        #expect(words.longestSince("2026-10-04", now: now) == "Your longest walk since October")
        #expect(words.longestSince("2025-12-20", now: now) == "Your longest walk since December 2025")
    }
}
