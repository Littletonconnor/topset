import Foundation
import Testing

@testable import Logging

@MainActor
@Suite("Rest done notification")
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
}
