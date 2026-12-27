import Foundation
import Testing

@testable import Settings
@testable import Training

@MainActor
@Suite("The scale on Body")
struct WeightHeroTests {
    private func trend(change: Double?) -> BodyTrend {
        BodyTrend(
            latest: BodyEntry(localDate: "2026-12-26", value: 181), average7d: 182, change4w: change, weeks: [])
    }

    @Test("the hand is at this week's average, and the band starts at the one 4 weeks ago")
    func band() {
        let hero = WeightHero(trend: trend(change: -1.5), lastLogged: .now)
        #expect(hero.now == 182)
        #expect(hero.from == 183.5)
        #expect(WeightHero(trend: trend(change: nil), lastLogged: .now).from == nil)
    }
}
