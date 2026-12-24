import Testing
import Training

@testable import Logging

@Suite("Live workout keypad context")
struct LiveWorkoutScreenEntryTests {
    @Test("a set's first RPE and a harder correction move the loads; an easier one or a clear never does")
    func ratingMovesNext() {
        #expect(LiveWorkoutScreen.ratingMovesNext(was: nil, now: 9))
        #expect(LiveWorkoutScreen.ratingMovesNext(was: 8, now: 9))
        #expect(!LiveWorkoutScreen.ratingMovesNext(was: 9, now: 8))
        #expect(!LiveWorkoutScreen.ratingMovesNext(was: 8, now: nil))
        #expect(!LiveWorkoutScreen.ratingMovesNext(was: nil, now: nil))
    }
}
