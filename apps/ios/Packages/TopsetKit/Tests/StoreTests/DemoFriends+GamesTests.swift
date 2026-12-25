import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Demo seed: games")
struct DemoFriendsGamesTests {
    @Test("games has one of each running, with the lifter's turn in most")
    func gamesAreOn() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        DemoSeed.apply(
            "games", to: context, defaults: try #require(UserDefaults(suiteName: "games-\(UUID().uuidString)")))
        let state = try #require(try context.fetch(FetchDescriptor<FriendsState>()).first)
        let running = state.challenges.running
        #expect(running.map(\.kind) == [.ball, .bingo, .sun, .relay, .match, .match])
        #expect(running.first?.ball?.canThrow == true && running[1].card?.count == 9)
        #expect(state.challenges.past.count == 2)
    }
}
