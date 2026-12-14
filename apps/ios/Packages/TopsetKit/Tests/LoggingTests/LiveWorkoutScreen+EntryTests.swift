import Foundation
import Testing
import Training

@testable import Logging

@Suite("Live workout keypad context")
struct LiveWorkoutScreenEntryTests {
    let sets = [
        SetInput(type: .warmup, loadLb: 135, reps: 5, rpe: nil),
        SetInput(type: .working, loadLb: 240, reps: 4, rpe: nil),
        SetInput(type: .working, loadLb: 235, reps: 4, rpe: nil),
    ]
    let started = Date(timeIntervalSince1970: 1_790_000_000)

    @Test("last time is the same working set, warm-ups aside")
    func sameSet() {
        let earlier = started.addingTimeInterval(-86_400)
        let second = LiveWorkoutScreen.lastTime(index: 1, sets: sets, performedAt: earlier, started: started)
        #expect(second?.loadLb == 235)
        #expect(second?.reps == 4)
        #expect(LiveWorkoutScreen.lastTime(index: 2, sets: sets, performedAt: earlier, started: started) == nil)
    }

    @Test("a session from this workout or later is not last time")
    func cutoff() {
        #expect(LiveWorkoutScreen.lastTime(index: 0, sets: sets, performedAt: started, started: started) == nil)
    }

    @Test("only a set's first RPE moves the loads; a correction or a clear never does")
    func firstRating() {
        #expect(LiveWorkoutScreen.isFirstRating(was: nil, now: 9))
        #expect(!LiveWorkoutScreen.isFirstRating(was: 8, now: 9))
        #expect(!LiveWorkoutScreen.isFirstRating(was: 8, now: nil))
        #expect(!LiveWorkoutScreen.isFirstRating(was: nil, now: nil))
    }
}
