import Contracts
import Foundation
import Store
import Testing

@testable import Home

/// Today's buttons open exactly what they name.
@MainActor
@Suite("Today's buttons")
struct TodayActionsTests {
    private let upper = ProgramDay(dayKey: "upper", name: "Upper", weekday: nil, prescriptions: [])
    private let lower = ProgramDay(dayKey: "lower", name: "Lower", weekday: nil, prescriptions: [])
    private var next: HomeToday.Next { HomeToday.Next(day: upper, date: .now) }

    private func change(_ kind: DatedChange.Kind) -> DatedChange {
        DatedChange(week: 1, dayKey: "lower", name: "Lower", plannedOn: .now, kind: kind, summary: "Rest day")
    }

    @Test("a rest day starts the next workout by name, with an empty one and a run under it")
    func rest() {
        for today in [
            HomeToday.rest(next: next), .off(day: lower, change: change(.rest), next: next),
        ] {
            let main = TodayActions.main(today)
            #expect(main.title == "Start Upper now")
            #expect(main.route == .startDay(upper))
            #expect(!main.isPlanned)
            #expect(TodayActions.links(today, hasAI: true).map(\.route) == [.startWorkout, .trackRun])
        }
    }

    @Test("with no workout to come, a rest day's button says it opens an empty one")
    func nothingNext() {
        for today in [
            HomeToday.rest(next: nil), .done(name: "Upper", on: .now, next: nil), .weekDone(count: 3, next: nil),
        ] {
            #expect(TodayActions.main(today).title == "Empty workout")
            #expect(TodayActions.main(today).route == .startWorkout)
        }
        #expect(TodayActions.links(.rest(next: nil), hasAI: false).map(\.route) == [.trackRun])
    }

    @Test("short on time, Start opens the workout cut to the time picked")
    func short() {
        #expect(
            TodayActions.main(.today(day: upper, week: 1), minutes: 25).route
                == .startDay(upper, size: .init(minutes: 25)))
        #expect(TodayActions.main(.today(day: upper, week: 1)).route == .startDay(upper))
        let again = NextAgain(workoutID: "ses_1", day: upper, last: .now)
        #expect(
            TodayActions.main(.again(again), minutes: 30).route
                == .doAgain(workoutID: "ses_1", size: .init(minutes: 30)))
    }

    @Test("a day moved later this week can still start now")
    func moved() {
        let today = HomeToday.off(day: lower, change: change(.moved(.now)), next: next)
        #expect(TodayActions.main(today).route == .startDay(lower))
        #expect(TodayActions.links(today, hasAI: false).isEmpty)
    }

    @Test("with no program the button opens Find my program itself, not the Train tab")
    func noProgram() {
        #expect(TodayActions.main(.noProgram).title == "Find my program")
        #expect(TodayActions.main(.noProgram).route == .newProgram(.forMe))
        #expect(TodayActions.links(.noProgram, hasAI: false).map(\.route) == [.startWorkout])
        #expect(TodayActions.links(.noProgram, hasAI: true).map(\.route) == [.startWorkout, .newProgram(.ask)])
    }

    @Test("a finished program offers itself again, and one way to something new")
    func ended() {
        let today = HomeToday.ended(name: "Base")
        #expect(TodayActions.main(today).route == .startAgain)
        #expect(TodayActions.links(today, hasAI: true).map(\.title) == ["Pick a new program"])
        #expect(TodayActions.links(today, hasAI: true).map(\.route) == [.programs])
    }

    @Test("the day's own workout is the one blue button, with nothing under it")
    func planned() {
        let today = HomeToday.today(day: upper, week: 2)
        #expect(TodayActions.main(today) == .init(title: "Start Upper", route: .startDay(upper)))
        #expect(TodayActions.links(today, hasAI: true).isEmpty)
    }
}
