#if canImport(UIKit)
    import Foundation
    import SwiftUI
    import Testing
    import UIKit

    @testable import AppFeature

    /// Counts how often a view was built, and holds what makes it build again.
    @Observable
    private final class Builds {
        /// Something the tabs' parent reads and the tab doesn't, such as the selected tab.
        var parentState = 0
        /// Something only the tab reads, such as how sync is going.
        var tabState = 0
        var inputs = TabInputs(now: Date(timeIntervalSince1970: 1_797_100_000), athleteID: "ath_1", reduceMotion: false)
        @ObservationIgnored var parent = 0
        @ObservationIgnored var tab = 0
    }

    private struct Parent: View {
        let builds: Builds

        var body: some View {
            builds.parent += 1
            let state = builds.parentState
            return VStack {
                Text(verbatim: "\(state)")
                SteadyTab(inputs: builds.inputs) { counted(builds) }.equatable()
            }
        }

        private func counted(_ builds: Builds) -> some View {
            builds.tab += 1
            return Text(verbatim: "\(builds.tabState)")
        }
    }

    @MainActor
    @Suite("Steady tab")
    struct SteadyTabTests {
        private static var shown: [UIWindow] = []

        @Test("a tab is built again for its own inputs and state, never because the tabs around it changed")
        func builtOnlyWhenItChanges() throws {
            let builds = Builds()
            // A window without a scene, as package tests have none, that stays shown; see HomeScreenTests.
            let made = (UIWindow.self as NSObject.Type).init()
            let window = try #require(made as? UIWindow)
            window.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
            window.rootViewController = UIHostingController(rootView: Parent(builds: builds))
            window.isHidden = false
            Self.shown.append(window)
            defer { window.rootViewController = nil }
            try waitUntil { builds.tab > 0 }
            settle(builds)
            // SwiftUI may build a view once more the first time it compares it,
            // so the first change around the tab isn't counted.
            try changeParent(builds)

            let tab = builds.tab
            for _ in 0..<3 { try changeParent(builds) }
            #expect(builds.tab == tab)

            let parentAfter = builds.parent
            builds.tabState += 1
            try waitUntil { builds.tab > tab }
            settle(builds)
            #expect(builds.parent == parentAfter)

            let tabAfter = builds.tab
            builds.inputs.now.addTimeInterval(86_400)
            try waitUntil { builds.tab > tabAfter }
        }

        private func changeParent(_ builds: Builds) throws {
            let before = builds.parent
            builds.parentState += 1
            try waitUntil { builds.parent > before }
            settle(builds)
        }

        /// Turns the run loop until ten turns pass with nothing built, so a build
        /// still on its way is counted where it belongs.
        private func settle(_ builds: Builds) {
            var quiet = 0
            var seen = (builds.tab, builds.parent)
            let deadline = ContinuousClock.now + .seconds(15)
            while quiet < 10, ContinuousClock.now < deadline {
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
                let latest = (builds.tab, builds.parent)
                quiet = latest == seen ? quiet + 1 : 0
                seen = latest
            }
        }

        /// Turns the run loop, which package tests don't have running, until `done`.
        private func waitUntil(_ done: () -> Bool) throws {
            let deadline = ContinuousClock.now + .seconds(15)
            while !done(), ContinuousClock.now < deadline {
                RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
            }
            try #require(done())
        }
    }
#endif
