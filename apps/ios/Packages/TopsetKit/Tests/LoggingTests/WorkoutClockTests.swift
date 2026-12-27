import Foundation
import Testing

@testable import Logging

@Suite("The workout's clock off its own screen")
struct WorkoutClockTests {
    private let start = Date(timeIntervalSinceReferenceDate: 788_918_400)

    @MainActor
    @Test("it counts hours past the first, as the workout's own does")
    func elapsed() {
        #expect(WorkoutClock.elapsed(42 * 60 + 10) == "42:10")
        #expect(WorkoutClock.elapsed(3600 + 2 * 60 + 10) == "1:02:10")
        #expect(WorkoutClock.elapsed(12 * 3600 + 41 * 60) == "12:41:00")
        #expect(WorkoutClock.elapsed(-3) == "0:00")
    }

    @MainActor
    @Test("a rest counts down, then the workout's own time is back")
    func rest() {
        let ends = start.addingTimeInterval(600)
        let resting = WorkoutClock(startedAt: start, restEndsAt: ends, at: start.addingTimeInterval(528))
        #expect(resting.isResting && !resting.isHot && resting.text == "1:12")
        #expect(WorkoutClock(startedAt: start, restEndsAt: ends, at: start.addingTimeInterval(599)).isHot)
        let over = WorkoutClock(startedAt: start, restEndsAt: ends, at: ends)
        #expect(!over.isResting && !over.isHot && over.text == "10:00")
    }
}
