import Store
import SwiftUI
import Testing

extension WholeAppTests {
    /// Opens the big rest timer from the bar, after the last warm-up.
    @MainActor
    @Suite("Rest timer", .serialized)
    struct RestTimer {
        @Test("is the time, its length and three buttons")
        func opens() async throws {
            let app = try OpenApp(DemoSeed.Scenario.midWorkout.rawValue, on: "workout")
            // From the next lift's page, so the bar names the lift it leads to.
            _ = try #require(await app.button(saying: "Barbell Row"))
            app.reading.buttons.first { $0.words.contains("Barbell Row") }?.tap()
            await app.reading.settle(limit: 20)
            app.reading.buttons.last { $0.words.contains("Log set W") }?.tap()
            await app.reading.settle(limit: 20)
            app.reading.buttons.first { $0.words.contains("Log set W") }?.tap()
            _ = try #require(await app.button(saying: "Rest, "))
            app.reading.buttons.first { $0.words.contains("Rest, ") }?.tap()
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            #expect(app.reading.words.contains("This rest"))
            #expect(app.reading.words.contains("−15 s"))
            #expect(app.reading.words.contains("1:00"))
            await app.close()
        }
    }
}
