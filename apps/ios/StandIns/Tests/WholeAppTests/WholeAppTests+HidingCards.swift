import SwiftUI
import Testing

extension WholeAppTests {
    /// ✕ on each card of Waiting on you.
    @MainActor
    @Suite("Hiding what waits", .serialized)
    struct HidingCards {
        /// A leg day too close to a run, a lift on hold, a max day to move, and all that friends ask.
        @Test("every card can be put away, whoever asks", arguments: ["long-run", "sore", "friends"])
        func every(seed: String) async throws {
            let app = try OpenApp(seed, on: "home")
            _ = try #require(await app.button(saying: "Hide "))
            #expect(app.reading.words.contains("Waiting on you"))
            var hidden: [String] = []
            for _ in 0..<20 where app.reading.words.contains("Waiting on you") {
                let hide = try #require(await app.button(saying: "Hide "))
                hidden.append(hide.words)
                hide.tap()
                await app.reading.settle(limit: 20)
            }
            #expect(!app.reading.words.contains("Waiting on you"), "still there after \(hidden)")
            for problem in Set(await app.problems()) { Issue.record("\(seed): \(problem)") }
            await app.close()
        }

        @Test("Undo brings it back")
        func undo() async throws {
            let app = try OpenApp("long-run", on: "home")
            let hide = try #require(await app.button(saying: "Hide "))
            hide.tap()
            await app.reading.settle(limit: 20)
            #expect(!app.reading.buttons.contains { $0.words == hide.words })
            try #require(await app.button(saying: "Undo")).tap()
            await app.reading.settle(limit: 20)
            #expect(app.reading.buttons.contains { $0.words == hide.words })
            await app.close()
        }
    }
}
