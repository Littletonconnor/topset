import Contracts
import DesignSystem
import Store
import Testing

@testable import Home

/// Today's card after two weeks away or more.
extension TodayCardTests {
    @MainActor
    @Test("back from a break it names the workout and says what is easier, lighter only after a long one")
    func back() {
        let day = ProgramDay(dayKey: "a", name: "Upper", weekday: nil, prescriptions: [slot("pull-up")])
        func card(_ layoff: Layoff, isEasy: Bool = true) -> TodayCard {
            TodayCard(
                today: .back(layoff, day: day), week: (6, 8), hasAI: false,
                opening: OpeningDay(day: day, isEasy: isEasy)
            ) { _ in }
        }
        let short = card(Layoff(week: 3, of: 8))
        #expect(short.eyebrowText.hasPrefix("Good to have you back\n~"))
        #expect(short.title == "Upper")
        #expect(short.detail == "Two sets of each lift today. The weights are where you left them.")
        #expect(short.picture == .lifter("pull-up"))
        let long = Layoff(week: 3, of: 8, isLighter: true)
        #expect(card(long).detail == "Two sets of each lift this week, a little lighter.")
        #expect(card(long, isEasy: false).detail == "Every set, a little lighter.")
        // Started weeks ago and never trained: no welcome back, and no weights left anywhere.
        let first = Layoff(week: 1, of: 8, isFirst: true)
        #expect(card(first).eyebrowText.hasPrefix("Week 1 of 8 · ~"))
        #expect(card(first).detail == "Two sets of each lift to start.")
        #expect(card(first, isEasy: false).detail == nil)
    }

    @MainActor
    @Test("later in the easy week it says so in place of the week's number")
    func easyWeek() {
        let day = ProgramDay(dayKey: "a", name: "Upper", weekday: .wed, prescriptions: [slot("pull-up")])
        let card = TodayCard(
            today: .today(day: day, week: 4), week: (4, 8), isEasyWeek: true, hasAI: false,
            opening: OpeningDay(day: day, isEasy: true)
        ) { _ in }
        #expect(card.eyebrowText.hasPrefix("Easy week · ~"))
        #expect(card.detail == "Two sets of each lift this week, a little lighter.")
    }

    @MainActor
    @Test("Start opens two sets of each lift after time away, or all of them once asked for")
    func allSets() {
        let day = ProgramDay(dayKey: "a", name: "Upper", weekday: nil, prescriptions: [slot("pull-up")])
        let today = HomeToday.back(Layoff(week: 3, of: 8), day: day)
        func route(_ allSets: Bool) -> HomeRoute {
            TodayActions.main(today, easy: EasySets(allSets: allSets) {}).route
        }
        #expect(route(false) == .startDay(day))
        #expect(route(true) == .startDay(day, size: .init(sets: .all)))
        #expect(TodayActions.links(today, hasAI: true).isEmpty)
    }
}
