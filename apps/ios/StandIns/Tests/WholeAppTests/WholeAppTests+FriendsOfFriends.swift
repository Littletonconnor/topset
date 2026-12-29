import Contracts
import Foundation
import Store
import SwiftData
import SwiftUI
import Testing

@testable import Friends

extension WholeAppTests {
    /// Riley's friends, whom the lifter can ask, and Kim, who asked the lifter through Maya.
    @MainActor
    @Suite("Friends of friends", .serialized)
    struct FriendsOfFriends {
        @Test("the count on a friend's page opens their friends, and Add says Asked at once")
        func asks() async throws {
            let app = try OpenApp("friends", on: "home")
            await app.reading.settle(limit: 20)
            // Friends comes before Your progress on Today, so the first See all is its own.
            try #require(app.reading.buttons.first { $0.words == "See all" }).tap()
            for tap in ["Riley, Push", "6 friends"] {
                let button = await app.button(saying: tap)
                try #require(button, "no \(tap) among \(app.reading.buttons.map(\.words).prefix(60))").tap()
            }
            await app.reading.settle(limit: 20)
            let words = app.reading.words
            #expect(words.contains("Dana Ruiz") && words.contains { $0.contains("Also friends with Jo and Maya") })
            #expect(words.contains("1 more shows here once they update Topset and tap OK on Today."))
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            // Dana is the only one not asked yet, so theirs is the only Add.
            try #require(app.reading.buttons.last { $0.words == "Add" }).tap()
            await app.reading.settle(limit: 20)
            #expect(!app.reading.buttons.contains { $0.words == "Add" })
            #expect(app.reading.words.filter { $0 == "Asked" }.count == words.filter { $0 == "Asked" }.count + 1)
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            await app.close()
        }

        @Test("someone asking waits on Today, named with the friends you share")
        func waits() async throws {
            let app = try OpenApp("friends", on: "home")
            await app.reading.settle(limit: 20)
            #expect(app.reading.words.contains { $0.contains("Kim wants to add you") })
            #expect(app.reading.words.contains { $0.contains("You both know Maya and Theo") })
            await app.close()
        }

        @Test(
            "either answer takes the question away and closes it", arguments: [("Add Kim", true), ("Not now", false)])
        func answers(_ button: String, _ yes: Bool) async throws {
            let container = try TopsetStore.makeContainer(inMemory: true)
            DemoSeed.apply("friends", to: container.mainContext)
            let book = FriendsBook(context: container.mainContext)
            let ask = try #require(book.state()?.tab.asks?.first)
            let sync = SyncService(container: container)
            let reading = ScreenReading(FriendAskSheet(ask: ask, sync: sync).modelContainer(container))
            await reading.settle(limit: 20)
            #expect(reading.words.contains { $0.contains("Add Kim Adler as a friend?") })
            try #require(reading.buttons.last { $0.words.contains(button) }).tap()
            #expect(book.state()?.tab.asks == [])
            let sent = try container.mainContext.fetch(FetchDescriptor<OutboxEntry>()).map(\.kind)
            #expect(sent.contains(yes ? .acceptFriendAsk : .declineFriendAsk))
            await reading.close()
        }
    }
}
