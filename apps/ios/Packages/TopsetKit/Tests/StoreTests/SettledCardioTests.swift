import Foundation
import Testing

@testable import Store

@Suite("Recordings that stay out")
struct SettledCardioTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("covers the same outing from any app, and nothing later that day")
    func covers() throws {
        let defaults = try #require(UserDefaults(suiteName: "settled-cardio-covers"))
        defaults.removePersistentDomain(forName: "settled-cardio-covers")
        SettledCardio.add(start, seconds: 2700, now: start, defaults)
        #expect(SettledCardio.covers(start.addingTimeInterval(120), seconds: 2600, defaults))
        #expect(!SettledCardio.covers(start.addingTimeInterval(7200), seconds: 2700, defaults))
        #expect(!SettledCardio.covers(start, seconds: 0, defaults))
    }

    @Test("forgets what is older than Health is read back")
    func forgets() throws {
        let defaults = try #require(UserDefaults(suiteName: "settled-cardio-forgets"))
        defaults.removePersistentDomain(forName: "settled-cardio-forgets")
        SettledCardio.add(start, seconds: 2700, now: start, defaults)
        let later = start.addingTimeInterval(60 * 86_400)
        SettledCardio.add(later, seconds: 600, now: later, defaults)
        #expect(!SettledCardio.covers(start, seconds: 2700, defaults))
        #expect(SettledCardio.covers(later, seconds: 600, defaults))
    }
}
