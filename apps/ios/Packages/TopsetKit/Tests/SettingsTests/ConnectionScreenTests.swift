import Foundation
import Testing

@testable import Settings

@MainActor
@Suite("A connection")
struct ConnectionScreenTests {
    @Test("last used reads today or yesterday with the time, else the date")
    func when() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        let now = Date(timeIntervalSince1970: 1_797_100_000)
        #expect(ConnectionScreen.when(now.addingTimeInterval(-60), now: now, calendar: calendar).hasPrefix("today "))
        #expect(
            ConnectionScreen.when(now.addingTimeInterval(-86_400), now: now, calendar: calendar).hasPrefix("yesterday ")
        )
        #expect(
            !ConnectionScreen.when(now.addingTimeInterval(-5 * 86_400), now: now, calendar: calendar).hasPrefix("today")
        )
    }
}
