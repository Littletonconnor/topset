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
                ("trophies", [], "All time · 1 more to catch Maya"),
                ("trophies", ["1, Maya"], "Maya’s trophies"),
                ("trophies", ["2, You"], "Your trophies"),
                ("trophies", ["2, You", "Tug of war"], "Tug of war"),
                ("records", [], "Last 3 months · You hold 2 records"),
                ("records", ["Bench press"], "to catch Riley"),
                ("records", ["Fastest mile"], "to catch Maya"),
                ("records", ["Most added"], "to catch Jo"),
                ("weeks", [], "Last 13 weeks · 1 more to catch Maya"),
                ("weeks", ["1, Maya"], "Weeks with the plan finished"),
                ("bests", [], "Last 3 months · 2 more to catch Riley"),
                ("bests", ["See all new bests"], "Overhead Press"),
            ]
            for page in pages {
                let app = try OpenApp("friends", on: "leaderboard-\(page.view)")
                var problems: [String] = []
                for tap in ["Leaderboard"] + page.taps {
                    problems += await app.problems()
                    guard let button = await app.button(saying: tap) else {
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

        @Test("says how to go first on every view while nobody has won, lifted or finished anything")
        func firstDay() async throws {
            let views = [
                (view: "trophies", says: ["Most challenges won", "Win one to take the lead", "Challenge Riley"]),
                ("records", ["Set the first record", "Start workout"]),
                ("weeks", ["Finish this week to go first", "How a week gets its plate"]),
                ("bests", ["Set the first new best", "Start workout"]),
            ]
            for (view, says) in views {
                let app = try OpenApp("first-friend", on: "leaderboard-\(view)")
                await app.button(saying: "Leaderboard")?.tap()
                for problem in Set(await app.problems()) { Issue.record("\(view): \(problem)") }
                for line in says {
                    #expect(
                        app.reading.words.contains { $0.contains(line) },
                        "\(view) doesn’t say \(line): \(app.reading.words.suffix(30))")
                }
                await app.close()
            }
        }

        @Test("a challenge won and a record taken each open their own page from Friends, once")
        func news() async throws {
            // The words that are waiting, which See of the list's two opens them, what their page says, and the way out.
            let waiting = [
                (row: "with Jo is over", see: 0, says: "Your 8th trophy", out: ["See how it went", "Done"]),
                (row: "You took a record", see: 1, says: "The squat record is yours", out: ["Done"]),
            ]
            for (row, see, says, out) in waiting {
                let app = try OpenApp("friends", on: "home")
                await app.reading.settle(limit: 20)
                app.reading.buttons.first { $0.words == "See all" }?.tap()
                await app.reading.settle(limit: 20)
                #expect(app.reading.words.contains { $0.contains(row) })
                let list = app.reading.buttons.filter { $0.words == "See" }.suffix(2)
                try #require(list.count == 2)
                list[list.startIndex + see].tap()
                for problem in Set(await app.problems()) { Issue.record("\(row): \(problem)") }
                #expect(app.reading.words.contains { $0.contains(says) }, "\(row): \(app.reading.words.suffix(30))")
                for tap in out {
                    app.reading.buttons.last { $0.words == tap }?.tap()
                    for problem in Set(await app.problems()) { Issue.record("\(row), \(tap): \(problem)") }
                }
                #expect(!app.reading.words.contains { $0.contains(row) }, "\(row) is still waiting")
                await app.close()
            }
        }
    }
}
