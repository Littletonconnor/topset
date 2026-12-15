import Testing
import Training

@testable import Logging

@Suite("Live workout keypad context")
struct LiveWorkoutScreenEntryTests {
    @Test("only a set's first RPE moves the loads; a correction or a clear never does")
    func firstRating() {
        #expect(LiveWorkoutScreen.isFirstRating(was: nil, now: 9))
        #expect(!LiveWorkoutScreen.isFirstRating(was: 8, now: 9))
        #expect(!LiveWorkoutScreen.isFirstRating(was: 8, now: nil))
        #expect(!LiveWorkoutScreen.isFirstRating(was: nil, now: nil))
    }
}
