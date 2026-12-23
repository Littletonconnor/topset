import Activities
import Foundation
import Testing

@testable import Widgets

struct TodayStateTests {
    let calendar: Calendar
    let now: Date

    init() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        self.calendar = calendar
        now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 7)))
    }

    func session(on localDate: String) -> WidgetSnapshot.Session {
        WidgetSnapshot.Session(
            name: "Deadlift", localDate: localDate, detail: "", week: "Week 3 of 8",
            exercises: [.init(id: "deadlift", name: "Deadlift", target: "3 × 3–5", load: "315 lb")], minutes: 45)
    }

    func snapshot(
        next: WidgetSnapshot.Session? = nil, running: WidgetSnapshot.Running? = nil,
        done: WidgetSnapshot.Done? = nil, finished: String? = nil
    ) -> WidgetSnapshot {
        WidgetSnapshot(
            writtenAt: now, next: next, week: WidgetSnapshot.Week(done: 0, target: nil, trained: []), lifts: [],
            running: running, doneToday: done, finishedProgram: finished)
    }

    @Test func todayReadsTheSizeAndTheFirstLift() {
        let state = TodayState(snapshot(next: session(on: "2026-12-09")), now: now, calendar: calendar)
        #expect(state.eyebrow(now: now, calendar: calendar) == "Today")
        #expect(state.detail == "1 exercise · 45 min")
        #expect(state.inline(now: now, calendar: calendar) == "Deadlift today")
        #expect(state.session?.exercises.first.map(TodayState.lift) == "Deadlift 315 lb")
        #expect(state.short(now: now, calendar: calendar) == "1 exercise")
    }

    @Test func aLaterDayNamesTheWorkoutAndItsDay() {
        let state = TodayState(snapshot(next: session(on: "2026-12-11")), now: now, calendar: calendar)
        #expect(state.eyebrow(now: now, calendar: calendar) == "Next · Friday")
        #expect(state.detail == "1 exercise · 45 min")
        #expect(state.inline(now: now, calendar: calendar) == "Deadlift on Friday")
        #expect(state.short(now: now, calendar: calendar) == "Friday")
    }

    @Test func aRunningWorkoutComesFirst() {
        let running = WidgetSnapshot.Running(
            name: "Deadlift", startedAt: now.addingTimeInterval(-18 * 60), setsDone: 4, setsTotal: 13,
            exerciseID: "deadlift", exercise: "Deadlift", setText: "Set 2 of 3", figure: "315 × 5")
        let done = WidgetSnapshot.Done(name: "Upper", detail: "13 sets · 44 min", topSet: nil)
        let state = TodayState(
            snapshot(next: session(on: "2026-12-09"), running: running, done: done), now: now, calendar: calendar)
        #expect(state.eyebrow(now: now, calendar: calendar) == "In progress")
        #expect(state.detail == "4 of 13 sets")
        #expect(state.nextSet == "Set 2 of 3 · 315 × 5")
        #expect(state.inline(now: now, calendar: calendar) == "Deadlift today")
    }

    @Test func aWorkoutDoneTodayMakesWayForTheNextOne() {
        let done = WidgetSnapshot.Done(name: "Deadlift", detail: "13 sets · 44 min", topSet: "315 × 5")
        let next = session(on: "2026-12-11")
        #expect(TodayState(snapshot(next: next, done: done), now: now, calendar: calendar) == .later(next))
        let state = TodayState(snapshot(done: done), now: now, calendar: calendar)
        #expect(state == .done(done))
        #expect(state.eyebrow(now: now, calendar: calendar) == "Done today")
        #expect(state.inline(now: now, calendar: calendar) == "Done today")
    }

    @Test func withoutAPlanItSaysWhatToDo() {
        #expect(TodayState(snapshot(finished: "Strength starter"), now: now) == .finished("Strength starter"))
        let none = TodayState(snapshot(), now: now)
        #expect(none == .noProgram)
        #expect(none.title == "Workout")
        #expect(none.inline(now: now) == "Start a workout")
    }

    @Test func itDrawsTheFirstLiftOrTheOneYouAreOn() {
        let running = WidgetSnapshot.Running(
            name: "Upper", startedAt: now, setsDone: 0, setsTotal: 3, exerciseID: "pull-up", exercise: "Pull-Up",
            setText: nil, figure: nil)
        let today = snapshot(next: session(on: "2026-12-09"))
        #expect(TodayState(today, now: now, calendar: calendar).liftID == "deadlift")
        #expect(TodayState(snapshot(running: running), now: now).liftID == "pull-up")
        #expect(TodayState(snapshot(), now: now).liftID == "back-squat")
    }

    @Test func theWeekRingLeavesAGapBetweenArcs() {
        #expect(WeekRing.start(0, of: 1) == 0)
        #expect(WeekRing.end(0, of: 1) == 1)
        #expect(WeekRing.start(1, of: 4) > 0.25)
        #expect(WeekRing.end(1, of: 4) < 0.5)
    }
}
