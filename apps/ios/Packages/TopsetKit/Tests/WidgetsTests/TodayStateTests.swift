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
        #expect(state.eyebrow == "Today")
        #expect(state.detail(now: now, calendar: calendar) == "1 exercise · 45 min")
        #expect(state.inline == "Deadlift today")
        #expect(state.session.flatMap(TodayState.first) == "Deadlift 315 lb")
    }

    @Test func aLaterDayIsARestDay() {
        let state = TodayState(snapshot(next: session(on: "2026-12-11")), now: now, calendar: calendar)
        #expect(state.eyebrow == "Rest day")
        #expect(state.detail(now: now, calendar: calendar) == "Friday · 1 exercise · 45 min")
        #expect(state.inline == "Rest day")
    }

    @Test func aRunningWorkoutComesFirst() {
        let running = WidgetSnapshot.Running(
            name: "Deadlift", startedAt: now.addingTimeInterval(-18 * 60), setsDone: 4, setsTotal: 13,
            exerciseID: "deadlift", exercise: "Deadlift", setText: "Set 2 of 3", figure: "315 × 5")
        let done = WidgetSnapshot.Done(name: "Upper", detail: "13 sets · 44 min", topSet: nil)
        let state = TodayState(
            snapshot(next: session(on: "2026-12-09"), running: running, done: done), now: now, calendar: calendar)
        #expect(state.eyebrow == "In progress")
        #expect(state.detail(now: now) == "4 of 13 sets")
        #expect(state.inline == "Deadlift today")
    }

    @Test func doneTodayBeatsTheNextPlan() {
        let done = WidgetSnapshot.Done(name: "Deadlift", detail: "13 sets · 44 min", topSet: "315 × 5")
        let state = TodayState(snapshot(next: session(on: "2026-12-11"), done: done), now: now, calendar: calendar)
        #expect(state == .done(done))
        #expect(state.eyebrow == "Done today")
        #expect(state.inline == "Done today")
    }

    @Test func withoutAPlanItSaysWhatToDo() {
        #expect(TodayState(snapshot(finished: "Strength starter"), now: now) == .finished("Strength starter"))
        let none = TodayState(snapshot(), now: now)
        #expect(none == .noProgram)
        #expect(none.title == "Workout")
        #expect(none.inline == "Start a workout")
    }

    @Test func theWeekRingLeavesAGapBetweenArcs() {
        #expect(WeekRing.start(0, of: 1) == 0)
        #expect(WeekRing.end(0, of: 1) == 1)
        #expect(WeekRing.start(1, of: 4) > 0.25)
        #expect(WeekRing.end(1, of: 4) < 0.5)
    }
}
