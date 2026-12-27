import SwiftUI
import Testing

extension WholeAppTests {
    /// Every page of the leaderboard, which starts as rows behind Today rather than a screen of its own.
    @MainActor
    @Suite("Leaderboard", .serialized)
    struct Leaderboard {
        @Test("opens from Today, and each view and what it opens reads well")
        func everyPage() async throws {
            // Each is the taps from Today to a page, and words that page has to say.
            let pages: [(view: String, taps: [String], says: String)] = [
                ("trophies", [], "1 to catch Maya"),
                ("trophies", ["1, Maya"], "Maya’s trophies"),
                ("trophies", ["2, You"], "Your trophies"),
                ("trophies", ["2, You", "Tug of war"], "Tug of war"),
                ("records", [], "You hold 2 records"),
                ("records", ["Bench press"], "to catch Riley"),
                ("records", ["Fastest mile"], "to catch Maya"),
                ("records", ["Most added"], "to catch Jo"),
                ("weeks", [], "1 week behind Maya"),
                ("weeks", ["1, Maya"], "Weeks finished"),
                ("bests", [], "2 to catch Riley"),
                ("bests", ["See all new bests"], "Overhead Press"),
            ]
            for page in pages {
                let app = try OpenApp("friends", on: "leaderboard-\(page.view)")
                var problems: [String] = []
                for tap in ["Leaderboard"] + page.taps {
                    problems += await app.problems()
                    guard let button = app.reading.buttons.last(where: { $0.words.contains(tap) && $0.isEnabled })
                    else {
                        problems.append("no \(tap) among \(app.reading.buttons.map(\.words).prefix(60))")
                        break
                    }
                    button.tap()
                }
                problems += await app.problems()
                let words = app.reading.words
                if !words.contains(where: { $0.contains(page.says) }) {
                    problems.append("doesn’t say \(page.says): \(words.suffix(40))")
                }
                for problem in Set(problems) { Issue.record("\(page.view) \(page.taps): \(problem)") }
                await app.close()
            }
        }

        @Test("a challenge won and a record taken each open their own page from Friends, once")
        func news() async throws {
            // The words that are waiting, the button that opens them, and what their page says.
            let waiting = [
                (row: "with Jo is over", button: "with Jo is over", says: "Your 8th trophy"),
                (row: "You took a record", button: "See", says: "The squat record is yours"),
            ]
            for (row, button, says) in waiting {
                let app = try OpenApp("friends", on: "home")
                await app.reading.settle(limit: 20)
                app.reading.buttons.first { $0.words == "See all" }?.tap()
                await app.reading.settle(limit: 20)
                #expect(app.reading.words.contains { $0.contains(row) })
                app.reading.buttons.last { $0.words == button || $0.words.contains(row) }?.tap()
                for problem in Set(await app.problems()) { Issue.record("\(row): \(problem)") }
                #expect(app.reading.words.contains { $0.contains(says) }, "\(row): \(app.reading.words.suffix(30))")
                app.reading.buttons.last { $0.words == "Done" }?.tap()
                for problem in Set(await app.problems()) { Issue.record("\(row), done: \(problem)") }
                #expect(!app.reading.words.contains { $0.contains(row) }, "\(row) is still waiting")
                await app.close()
            }
        }
    }
}
