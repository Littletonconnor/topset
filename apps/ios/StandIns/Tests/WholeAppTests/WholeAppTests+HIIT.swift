import Store
import SwiftUI
import Testing

extension WholeAppTests {
    /// Types a HIIT workout from + on Train and opens it.
    @MainActor
    @Suite("HIIT workout", .serialized)
    struct HIIT {
        @Test("two moves typed, then Start, open in rounds")
        func whole() async throws {
            let app = try OpenApp(DemoSeed.Scenario.week3.rawValue, on: "programs")
            try #require(await app.button(saying: "HIIT workout")).tap()
            try await add("goblet sq", tapping: "Goblet Squat", in: app)
            try await add("zorbles", tapping: "My own", in: app)
            try #require(await app.button(saying: "Done")).tap()
            await app.reading.settle(limit: 20)
            let start = try #require(await app.button(saying: "Start"))
            #expect(app.reading.words.contains { $0.contains("3 rounds, 15 s rest") })
            for problem in Set(await app.problems()) { Issue.record("the list: \(problem)") }
            #expect(app.reading.words.contains { $0.contains("zorbles") })
            start.tap()
            await app.reading.settle(limit: 20)
            await app.close()
            // A sheet that closes itself runs no `onDismiss` here, so the workout opens as from its bar.
            let workout = try OpenApp("none", on: "workout", lifter: app.container)
            await workout.reading.settle(limit: 20)
            for problem in Set(await workout.problems()) { Issue.record("the workout: \(problem)") }
            #expect(workout.reading.words.contains { $0.contains("Round 1 of 3") })
            await workout.close()
        }

        private func add(_ typed: String, tapping card: String, in app: OpenApp) async throws {
            await app.reading.settle(limit: 20)
            try #require(app.reading.fields.last).type(typed)
            try #require(await app.button(saying: card)).tap()
            _ = try #require(await app.button(saying: "Add a note"))
            for problem in Set(await app.problems()) { Issue.record("\(card): \(problem)") }
            try #require(await app.button(saying: "Add")).tap()
            await app.reading.settle(limit: 20)
        }
    }
}
