import SwiftUI
import Testing

extension WholeAppTests {
    /// Who won a finished challenge, from opening the app to looking back at it.
    @MainActor
    @Suite("Who won a challenge", .serialized)
    struct WhoWon {
        @Test("coming into the app opens a new result by itself, and closing it is the end of it")
        func opensItself() async throws {
            let app = try OpenApp("friends")
            #expect(await app.button(saying: "See how it went") != nil, "\(app.reading.words.suffix(30))")
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            #expect(app.reading.words.contains("You won"))
            #expect(app.reading.words.contains { $0.contains("against Jo") })
            app.reading.buttons.last { $0.words == "See how it went" }?.tap()
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            app.reading.buttons.last { $0.words == "Done" }?.tap()
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            #expect(!app.reading.words.contains("You won"))
            #expect(!app.reading.words.contains { $0.contains("with Jo is over") })
            await app.close()
        }

        @Test("Past challenges says who won each, and a friend's win opens on their cup")
        func lookingBack() async throws {
            let app = try OpenApp("friends", on: "home")
            await app.reading.settle(limit: 20)
            app.reading.buttons.first { $0.words == "See all" }?.tap()
            for tap in ["Past challenges", "Riley won"] {
                for problem in Set(await app.problems()) { Issue.record("\(problem)") }
                let button = await app.button(saying: tap)
                #expect(button != nil, "no \(tap) among \(app.reading.buttons.map(\.words).suffix(40))")
                button?.tap()
            }
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            #expect(app.reading.words.contains("Riley won"), "\(app.reading.words.suffix(30))")
            #expect(await app.button(saying: "Challenge Riley again") != nil)
            await app.close()
        }
    }
}
