import SwiftUI
import Testing

extension WholeAppTests {
    /// Riley opened the lifter's link today.
    @MainActor
    @Suite("A friend joins", .serialized)
    struct Joined {
        @Test("Today says so once, and its button starts a challenge with them")
        func once() async throws {
            let app = try OpenApp("first-friend", on: "home")
            let button = try #require(await app.button(saying: "Challenge Riley"))
            #expect(app.reading.words.contains { $0.contains("Riley joined") })
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            button.tap()
            await app.reading.settle(limit: 20)
            #expect(app.reading.words.contains { $0.contains("New challenge") })
            #expect(!app.reading.words.contains { $0.contains("Riley joined") })
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            await app.close()
        }

        @Test("✕ puts it away")
        func hide() async throws {
            let app = try OpenApp("first-friend", on: "home")
            try #require(await app.button(saying: "Hide Riley joined")).tap()
            await app.reading.settle(limit: 20)
            #expect(!app.reading.words.contains { $0.contains("Riley joined") })
            await app.close()
        }
    }
}
