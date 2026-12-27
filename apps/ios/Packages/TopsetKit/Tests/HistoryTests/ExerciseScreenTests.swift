import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Exercise screen")
struct ExerciseScreenTests {
    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    @Test("only the ranges shorter than a lift's history are offered, then All")
    func ranges() {
        #expect(ExerciseScreen.Period.available(since: nil, now: day(0)).isEmpty)
        #expect(ExerciseScreen.Period.available(since: day(-45), now: day(0)).isEmpty)
        #expect(
            ExerciseScreen.Period.available(since: day(-120), now: day(0)) == [.threeMonths, .all])
        #expect(ExerciseScreen.Period.available(since: day(-800), now: day(0)) == ExerciseScreen.Period.allCases)
    }
}
