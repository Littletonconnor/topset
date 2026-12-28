import SwiftUI
import Testing

extension WholeAppTests {
    /// The challenges that start themselves: every page is a few taps in from Today.
    @MainActor
    @Suite("Automatic challenges", .serialized)
    struct AutomaticChallenges {
        /// Taps through from Friends, and says what went wrong on the way.
        private func follow(_ taps: [String], in app: OpenApp) async -> [String] {
            var problems = await app.problems()
            // The only one on Today.
            app.reading.buttons.first { $0.words == "See all" }?.tap()
            for tap in taps {
                problems += await app.problems()
                guard let button = app.reading.buttons.last(where: { $0.words.contains(tap) && $0.isEnabled }) else {
                    return problems + ["no \(tap) among \(app.reading.buttons.map(\.words).prefix(60))"]
                }
                button.tap()
            }
            return problems + (await app.problems())
        }

        @Test("the page of switches and each one under way open from Friends")
        func pages() async throws {
            let pages: [(taps: [String], says: String)] = [
                (["Automatic challenges"], "2.4 mi behind Maya"),
                (["Automatic challenges", "2.4 mi behind Maya"], "9.2 mi"),
                (["Automatic challenges", "Finish your plan You’re 2nd of 3"], "31 of 48 sets"),
                (["Automatic challenges", "5 new bests behind Riley"], "9 new bests"),
            ]
            for page in pages {
                let app = try OpenApp("friends", on: "home")
                for problem in Set(await follow(page.taps, in: app)) { Issue.record("\(page.taps): \(problem)") }
                #expect(
                    app.reading.words.contains { $0.contains(page.says) },
                    "\(page.taps) doesn’t say \(page.says): \(app.reading.words.suffix(40))")
                await app.close()
            }
        }

        @Test("a friend's ask goes once it is answered, and turns that one on")
        func ask() async throws {
            let app = try OpenApp("friends", on: "home")
            for problem in Set(await follow(["See all"], in: app)) { Issue.record("\(problem)") }
            #expect(app.reading.words.contains { $0.contains("Maya turned on Fastest mile") })
            #expect(app.reading.words.contains { $0.contains("3 on") })
            app.reading.buttons.last { $0.words == "Join" }?.tap()
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            #expect(!app.reading.words.contains { $0.contains("Maya turned on") })
            #expect(app.reading.words.contains { $0.contains("4 on") })
            await app.close()
        }

        @Test("a month won opens its cup, once")
        func won() async throws {
            let app = try OpenApp("games", on: "home")
            for problem in Set(await follow([], in: app)) { Issue.record("\(problem)") }
            // The record taken is under it and has the last See.
            app.reading.buttons.filter { $0.words == "See" }.dropLast().last?.tap()
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            #expect(app.reading.words.contains("See the leaderboard"), "\(app.reading.words)")
            app.reading.buttons.last { $0.words == "Done" }?.tap()
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            #expect(!app.reading.words.contains { $0.contains("3 weeks of 4") })
            await app.close()
        }
    }
}
