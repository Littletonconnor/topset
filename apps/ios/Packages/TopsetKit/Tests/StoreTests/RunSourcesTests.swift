import Foundation
import Testing

@testable import Store

@Suite("Runs from your apps")
struct RunSourcesTests {
    @Test("an app turned off is skipped until it's turned on again")
    func toggles() throws {
        let defaults = try #require(UserDefaults(suiteName: "RunSourcesTests.\(UUID().uuidString)"))
        #expect(RunSources.skipped(defaults).isEmpty)
        RunSources.set("Strava", on: false, defaults)
        RunSources.set("Nike Run Club", on: false, defaults)
        #expect(RunSources.skipped(defaults) == ["Strava", "Nike Run Club"])
        RunSources.set("Strava", on: true, defaults)
        #expect(RunSources.skipped(defaults) == ["Nike Run Club"])
    }

    @Test("one turned off by the name Health gave it stays off under the name the lifter knows")
    func olderNames() throws {
        let defaults = try #require(UserDefaults(suiteName: "RunSourcesTests.\(UUID().uuidString)"))
        defaults.set(["Connect", "Sam's Apple Watch"], forKey: RunSources.key)
        #expect(RunSources.skipped(defaults) == ["Garmin", "Apple Watch"])
        RunSources.set("Garmin", on: true, defaults)
        #expect(RunSources.skipped(defaults) == ["Apple Watch"])
    }
}
