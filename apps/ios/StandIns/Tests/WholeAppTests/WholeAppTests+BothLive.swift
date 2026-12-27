import SwiftUI
import Testing

extension WholeAppTests {
    /// A workout and cardio under way at once, put away to the one bar above the tabs.
    @MainActor
    @Suite("Workout and cardio together", .serialized)
    struct BothLive {
        @Test("one bar shows both, and its bubble pauses, closes and opens either")
        func both() async throws {
            let app = try OpenApp("mid-workout", on: "programs")
            func has(_ words: String) -> Bool { app.reading.buttons.contains { $0.words.contains(words) } }
            func tap(_ words: String) async throws {
                await app.reading.settle(limit: 20)
                let button = app.reading.buttons.last { $0.words.contains(words) && $0.isEnabled }
                try #require(button, "no \(words) among \(app.reading.buttons.map(\.words))").tap()
                for problem in Set(await app.problems()) { Issue.record("after \(words): \(problem)") }
            }
            /// The bar is the last button while the bubble is closed.
            func tapBar() async throws {
                await app.reading.settle(limit: 20)
                try #require(app.reading.buttons.last).tap()
                for problem in Set(await app.problems()) { Issue.record("after the bar: \(problem)") }
            }

            try await tap("Minimize")
            #expect(has("Next · "), "alone, the workout has the bar to itself")
            try await tap("Outdoor walk")
            try await Task.sleep(for: .seconds(4))
            try await tap("Use the app while you go")
            #expect(!has("Next · ") && !has("Pause"), "both in the bar: only their clocks")

            try await tapBar()
            #expect(has("Next · "))
            try await tap("Pause")
            #expect(has("Resume"), "the bubble stays open on a pause")
            try await tap("Next · ")
            #expect(has("Minimize"), "its row opens the workout")

            try await tap("Minimize")
            #expect(!has("Next · "), "the bubble closed as the workout opened")
            try await tapBar()
            try await tap("Outdoor walk")
            #expect(has("Use the app while you go"), "its row opens the walk")
            await app.close()
        }
    }
}
