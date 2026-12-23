import Foundation
import Testing
import UserNotifications

@testable import Logging

@Suite("Rest alert")
@MainActor
struct RestAlertTests {
    let now = Date(timeIntervalSince1970: 1_796_000_000)

    @Test("it waits for the rest's end, and not for a rest that has ended")
    func interval() {
        #expect(RestAlert.interval(until: now.addingTimeInterval(150), now: now) == 150)
        #expect(RestAlert.interval(until: now.addingTimeInterval(180), now: now) == 180)
        #expect(RestAlert.interval(until: nil, now: now) == nil)
        #expect(RestAlert.interval(until: now, now: now) == nil)
        #expect(RestAlert.interval(until: now.addingTimeInterval(-5), now: now) == nil)
    }

    @Test("it sounds by default, with no saved preferences")
    func wantedByDefault() {
        #expect(RestAlert.wanted(by: nil))
    }

    @Test("it schedules only when the lifter allows notifications")
    func allowed() {
        #expect(RestAlert.allowed(.authorized))
        #expect(RestAlert.allowed(.provisional))
        #expect(!RestAlert.allowed(.denied))
        #expect(!RestAlert.allowed(.notDetermined))
    }

    @Test("with no set left to name, it says the next set is ready")
    func bodyWithoutNext() {
        #expect(RestAlert.body(next: nil) == "Your next set is ready.")
    }
}
