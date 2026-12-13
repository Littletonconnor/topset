import Activities
import Foundation
import Testing

@testable import Logging

@MainActor
@Suite("Rest over notification")
struct RestNotificationTests {
    let now = Date(timeIntervalSince1970: 1_000_000)

    @Test("it fires when the rest ends, so an adjusted rest moves it")
    func followsTheTimer() {
        #expect(RestNotification.interval(until: now.addingTimeInterval(150), now: now) == 150)
        #expect(RestNotification.interval(until: now.addingTimeInterval(180), now: now) == 180)
    }

    @Test("a rest that ended, was skipped or never started has none")
    func none() {
        #expect(RestNotification.interval(until: nil, now: now) == nil)
        #expect(RestNotification.interval(until: now, now: now) == nil)
        #expect(RestNotification.interval(until: now.addingTimeInterval(-5), now: now) == nil)
    }

    @Test("it names the set that comes next")
    func namesTheNextSet() {
        let next = WorkoutActivityAttributes.NextSet(
            exercise: "Bench Press", exerciseID: "barbell-bench-press", number: 3, count: 4, figure: "185 × 8",
            target: nil, lastTime: nil)
        #expect(RestNotification.body(next: next) == "Bench Press, set 3 of 4: 185 × 8.")
        #expect(RestNotification.body(next: nil) == "Your next set is ready.")
    }
}
