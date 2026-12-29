import Contracts
import Foundation
import Testing

@testable import Store

@Suite("What Apple signed")
struct MembershipFactsTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private func day(_ days: Double) -> Date { now.addingTimeInterval(days * 86_400) }

    @Test("a free week is free until it ends, then ended")
    func freeWeek() {
        let facts = MembershipFacts(plan: .yearly, ends: day(7), isFree: true, renews: true)
        #expect(facts.standing(at: now) == .init(state: .free, plan: .yearly, until: day(7), renews: true))
        #expect(facts.standing(at: day(8)) == .init(state: .ended, plan: .yearly, until: day(7)))
    }

    @Test("a card that fails keeps training open for as long as Apple keeps trying")
    func grace() {
        let facts = MembershipFacts(plan: .monthly, ends: day(-1), renews: true, graceEnds: day(15))
        #expect(facts.standing(at: now) == .init(state: .paymentFailed, plan: .monthly, until: day(15), renews: true))
        #expect(facts.standing(at: day(16)).state == .ended)
    }

    @Test("a refund ends it at once")
    func refund() {
        let facts = MembershipFacts(plan: .yearly, ends: day(300), renews: true, refunded: day(-2))
        #expect(facts.standing(at: now) == .init(state: .ended, plan: .yearly, until: day(-2)))
    }
}
