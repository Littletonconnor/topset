import Contracts
import Foundation
import Testing

@testable import Settings

@MainActor
@Suite("Body's big number")
struct BodyHeroTests {
    private let now = Date(timeIntervalSince1970: 1_797_100_000)

    @Test("says when the last entry was, in sentence case, before there are 4 weeks")
    func whenOnly() {
        #expect(BodyHero.context(.bodyFatPct, change: nil, lastLogged: now, now: now) == "Logged today")
        let older = BodyHero.context(
            .bodyFatPct, change: nil, lastLogged: now.addingTimeInterval(-5 * 86_400), now: now)
        #expect(older.hasPrefix("Last logged "))
    }

    @Test("leads with the 4-week change once there is one")
    func changeFirst() {
        #expect(
            BodyHero.context(.bodyFatPct, change: -1, lastLogged: now, now: now) == "Down 1% in 4 weeks · Logged today")
    }
}
