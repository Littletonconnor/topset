import Foundation
import Store
import Testing

extension WholeAppTests {
    /// Opens every screen of the app on Linux with demo lifters on the phone, and reads what is on it.
    @MainActor
    @Suite("Every screen", .serialized)
    struct EveryScreen {
        /// The screens the Simulator sweep opens, so a screen added there is read here too.
        static let screens: [String] = {
            // linux.sh lays TopsetUITests beside the app's own targets.
            let sweep = URL(filePath: #filePath).appending(path: "../../../Sources/TopsetUITests/Screens.swift")
                .standardized
            return ((try? String(contentsOf: sweep, encoding: .utf8)) ?? "").matches(of: #/"([a-z_-]+)"/#).map {
                String($0.1)
            }
        }()

        @Test("reads well for a lifter in pounds and one in kilograms", arguments: ["week3", "kilograms"])
        func read(_ seed: String) async throws {
            #expect(Self.screens.count > 30)
            for screen in Self.screens { try await check(seed, screen) }
        }

        // The lifter at the limits has every screen read in `Limits`, on training loaded once.
        @Test("reads well for every demo lifter", arguments: DemoSeed.Scenario.allCases.filter { $0 != .limits })
        func everyLifter(_ seed: DemoSeed.Scenario) async throws {
            for screen in ["home", "programs", "history", "workout"] { try await check(seed.rawValue, screen) }
        }

        private func check(_ seed: String, _ screen: String) async throws {
            let app = try OpenApp(seed, on: screen)
            for problem in Set(await app.problems()) { Issue.record("\(screen) for \(seed): \(problem)") }
            await app.close()
        }
    }
}
