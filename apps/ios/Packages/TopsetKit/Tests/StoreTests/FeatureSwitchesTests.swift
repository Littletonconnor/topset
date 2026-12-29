import Contracts
import Foundation
import Testing

@testable import Store

@MainActor
@Suite("Feature switches")
struct FeatureSwitchesTests {
    private let defaults: UserDefaults

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "features-\(UUID().uuidString)"))
    }

    private func switches(build: String = "682.1") -> FeatureSwitches { FeatureSwitches(defaults, build: build) }

    @Test("everything is off until the server says otherwise, and off again when it takes it back")
    func follows() {
        let switches = switches()
        #expect(!switches.isOn(.paywall))
        switches.take(FeatureListRecord(features: ["paywall"]))
        #expect(switches.isOn(.paywall))
        switches.take(FeatureListRecord(features: []))
        #expect(!switches.isOn(.paywall))
    }

    @Test("the last answer holds with no signal, and one newer than this build is skipped")
    func keeps() {
        switches().take(FeatureListRecord(features: ["from_next_year", "paywall"]))
        #expect(switches().isOn(.paywall))
    }

    @Test("signing out turns them off for whoever is next")
    func forgets() {
        let switches = switches()
        switches.take(FeatureListRecord(features: ["paywall"], oldestBuild: 700))
        switches.forget()
        #expect(!switches.isOn(.paywall) && !self.switches().isOn(.paywall))
        #expect(self.switches().needsUpdate, "the build is as old as it was")
    }

    @Test(
        "only a build older than the server asks for says there is an update",
        arguments: [("681.4", true), ("682.1", false), ("700.1", false), ("", false)])
    func update(build: String, asks: Bool) {
        let switches = switches(build: build)
        #expect(!switches.needsUpdate)
        switches.take(FeatureListRecord(features: [], oldestBuild: 682))
        #expect(switches.needsUpdate == asks)
    }

    @Test("an update comes from where the app did")
    func link() {
        #expect(AppUpdate.url(for: "testflight")?.scheme == "itms-beta")
        #expect(AppUpdate.url(for: "app-store")?.host() == "apps.apple.com")
    }
}
