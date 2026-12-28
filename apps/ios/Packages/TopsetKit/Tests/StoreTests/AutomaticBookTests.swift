import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Automatic challenges book")
struct AutomaticBookTests {
    let container: ModelContainer
    let book: AutomaticBook

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = AutomaticBook(context: container.mainContext)
        let state = FriendsState(at: .now)
        container.mainContext.insert(state)
        state.apply(DemoFriends(now: .now).automatic)
        try container.mainContext.save()
    }

    private var record: AutomaticChallengesRecord? {
        FriendsBook(context: container.mainContext).state()?.automatic
    }
    private var outbox: [OutboxEntry] {
        (try? container.mainContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []
    }

    private func date(_ text: String) throws -> Date { try #require(LocalDate.date(from: text)) }

    @Test("a switch shows at once, answers a friend and is queued for the server")
    func on() throws {
        book.set(.fastestMile, on: true)
        let mile = try #require(record?[.fastestMile])
        #expect(mile.on && mile.answered)
        #expect(mile.startsOn != nil)
        #expect(outbox.map(\.recordID) == ["fastest_mile"])
    }

    @Test("off drops where it stood and leaves the others alone")
    func off() throws {
        book.set(.miles, on: false)
        #expect(record?[.miles]?.on == false)
        #expect(record?[.miles]?.now == nil)
        #expect(record?[.miles]?.startsOn == nil)
        #expect(record?[.plan]?.now != nil)
    }

    @Test("a weekly one starts on the next Monday, today included, and a monthly one counts the month so far")
    func starts() throws {
        #expect(AutomaticBook.startsOn(.miles, at: try date("2026-12-23")) == "2026-12-28")
        #expect(AutomaticBook.startsOn(.miles, at: try date("2026-12-27")) == "2026-12-28")
        #expect(AutomaticBook.startsOn(.plan, at: try date("2026-12-28")) == "2026-12-28")
        #expect(AutomaticBook.startsOn(.newBests, at: try date("2026-12-23")) == "2026-12-01")
    }
}
