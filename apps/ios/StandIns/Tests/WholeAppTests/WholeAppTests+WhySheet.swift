import Store
import SwiftUI
import Testing

extension WholeAppTests {
    /// Opens Why this weight from the lift's ⋯ in a workout, for lifters whose weight comes from different places.
    @MainActor
    @Suite("Why this weight", .serialized)
    struct WhySheet {
        /// A lifter, the headline over their first lift, and a line only that sheet has.
        nonisolated static let lifters: [(DemoSeed.Scenario, String, String)] = [
            (.percent, "235 lb starts the climb", "Max goes up to 325 lb"),
            (.timeOff, "Up 5 lb", "Goes up at"),
            (.stuck, "Same weight, more reps", "10, 10, 10"),
            (.week3, "Lighter today", "Last time"),
            (.layoff, "Back after a break", "Settling in"),
            (.firstDay, "A light weight to start from", "Set by today's sets"),
        ]

        @Test("says why, and what moves the weight", arguments: lifters)
        func opens(_ seed: DemoSeed.Scenario, _ title: String, _ detail: String) async throws {
            let app = try OpenApp(seed.rawValue, on: "workout")
            _ = try #require(await app.button(saying: "Why this weight"))
            // The first is on the lift that is open; the rest are on the pages after it.
            app.reading.buttons.first { $0.words.contains("Why this weight") }?.tap()
            for problem in Set(await app.problems()) { Issue.record("\(seed): \(problem)") }
            #expect(app.reading.words.contains(title))
            #expect(app.reading.words.contains(detail))
            await app.close()
        }
    }
}
