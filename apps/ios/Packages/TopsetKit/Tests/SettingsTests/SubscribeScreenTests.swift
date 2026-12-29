import Contracts
import Foundation
import Store
import Testing

@testable import Settings

@MainActor
@Suite("Subscribe screen")
struct SubscribeScreenTests {
    private let now = Date.now

    @Test("a first week says it is free, and until when")
    func freeWeek() throws {
        #expect(SubscribeText.title(freeDays: 7, joined: now, now: now) == "Your first week is free")
        #expect(SubscribeText.button(freeDays: 7) == "Start my free week")
        let first = try #require(Calendar.current.date(byAdding: .day, value: 7, to: now))
        #expect(
            SubscribeText.detail(freeDays: 7, now: now)
                == "Nothing to pay until \(first.formatted(.dateTime.month(.wide).day())).")
    }

    @Test("another length of free time is never called a week")
    func otherLength() {
        #expect(SubscribeText.title(freeDays: 14, joined: now, now: now) == "Start for free")
        #expect(SubscribeText.button(freeDays: 14) == "Start for free")
    }

    @Test("someone whose free week is used carries on with the week they are on")
    func carryOn() throws {
        let joined = try #require(Calendar.current.date(byAdding: .day, value: -8, to: now))
        #expect(SubscribeText.title(freeDays: nil, joined: joined, now: now) == "Carry on with week 2")
        #expect(SubscribeText.button(freeDays: nil) == "Subscribe")
    }
}
