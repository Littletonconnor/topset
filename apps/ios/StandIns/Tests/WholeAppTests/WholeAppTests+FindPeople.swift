import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Testing

@testable import Friends
@testable import Store

extension WholeAppTests {
    /// Find people from You, with the demo's 214 lifters.
    @MainActor
    @Suite("Find people", .serialized)
    struct FindPeople {
        @Test("You says how many lifters there are, and opens their names with Add")
        func opens() async throws {
            let app = try OpenApp("friends", on: "you")
            await app.reading.settle(limit: 20)
            let row = await app.button(saying: "Find people")
            try #require(row, "no Find people among \(app.reading.buttons.map(\.words).prefix(60))").tap()
            await app.reading.settle(limit: 20)
            let words = app.reading.words
            for line in ["214 lifters", "Aaron B.", "Also friends with Maya", "Friends", "Asked"] {
                #expect(words.contains { $0.contains(line) }, "no \(line)")
            }
            #expect(words.contains("3 more show here once Topset has told them."))
            let adds = app.reading.buttons.filter { $0.words == "Add" }.count
            try #require(app.reading.buttons.first { $0.words == "Add" }).tap()
            await app.reading.settle(limit: 20)
            #expect(app.reading.buttons.filter { $0.words == "Add" }.count == adds - 1)
            for problem in Set(await app.problems()) { Issue.record("\(problem)") }
            await app.close()
        }

        @Test("a lifter not told yet has the card on Today, and OK lists them")
        func told() async throws {
            let container = try TopsetStore.makeContainer(inMemory: true)
            DemoSeed.apply("friends", to: container.mainContext)
            let book = FriendsBook(context: container.mainContext)
            var sharing = try #require(book.state()?.sharing)
            sharing.listed = .untold
            book.state()?.apply(sharing)
            let sync = SyncService(container: container)
            let reading = ScreenReading(
                FriendsWaiting(sync: sync) { AnyView(WaitingSection(items: $0) { _ in }) }.modelContainer(container))
            await reading.settle(limit: 20)
            #expect(reading.words.contains { $0.contains("Lifters can find you by name") })
            try #require(reading.buttons.first { $0.words.hasPrefix("OK") }).tap()
            #expect(book.state()?.sharing.listed == .on)
            await reading.close()
        }
    }
}
