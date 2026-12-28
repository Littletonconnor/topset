import SwiftUI
import Testing

extension WholeAppTests {
    /// Today's parts are always in the same places, so a lifter learns where each is.
    @MainActor
    @Suite("Today's order", .serialized)
    struct HomeOrder {
        @Test("the program, then Friends, with the leaderboard over a card for every challenge")
        func friends() async throws {
            let app = try OpenApp("friends", on: "home")
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            let words = app.reading.words
            let order = ["Start ", "See all", "Leaderboard"].map { part in words.firstIndex { $0.contains(part) } ?? -1
            }
            #expect(!order.contains(-1) && order == order.sorted(), "\(words)")
            let after = words.suffix(from: max(order[2], 0))
            #expect(after.count { $0.contains(" left") } > 1, "\(words)")
            #expect(!words.contains("Your progress"))
            await app.close()
        }
    }
}
