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
}
