import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Exercise screen")
struct ExerciseScreenTests {
    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    @Test("since names the year only for a date before this year")
    func sinceYear() {
        let now = day(0)
        let lastYear = Calendar.current.date(byAdding: .year, value: -1, to: now) ?? now
        #expect(ExerciseScreen.since(now, now: now) == "since \(now.formatted(.dateTime.month(.abbreviated).day()))")
        #expect(
            ExerciseScreen.since(lastYear, now: now)
                == "since \(lastYear.formatted(.dateTime.month(.abbreviated).day().year()))")
    }

    @Test("only the ranges shorter than a lift's history are offered, then All")
    func ranges() {
        #expect(ExerciseScreen.Period.available(since: nil, now: day(0)).isEmpty)
        #expect(ExerciseScreen.Period.available(since: day(-45), now: day(0)).isEmpty)
        #expect(
            ExerciseScreen.Period.available(since: day(-120), now: day(0)) == [.threeMonths, .all])
        #expect(ExerciseScreen.Period.available(since: day(-800), now: day(0)) == ExerciseScreen.Period.allCases)
    }
}
