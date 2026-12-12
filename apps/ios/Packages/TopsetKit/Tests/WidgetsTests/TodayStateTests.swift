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

    @Test func todayReadsTheWeekAndTheSize() {
        let state = TodayState(snapshot(next: session(on: "2026-12-09")), now: now, calendar: calendar)
        #expect(state.eyebrow(now: now) == "Today · Week 3 of 8")
        #expect(state.eyebrow(now: now, short: true) == "Today · Week 3")
        #expect(state.detail(now: now, calendar: calendar) == "1 exercise · 45 min")
        #expect(state.inline(now: now, calendar: calendar) == "Deadlift today")
    }

    @Test func aLaterDayIsARestDay() {
        let state = TodayState(snapshot(next: session(on: "2026-12-11")), now: now, calendar: calendar)
        #expect(state.eyebrow(now: now) == "Rest day")
        #expect(state.detail(now: now, calendar: calendar) == "Friday · 1 exercise · 45 min")
        #expect(state.inline(now: now, calendar: calendar) == "Deadlift on Friday")
    }

    @Test func aRunningWorkoutComesFirst() {
        let running = WidgetSnapshot.Running(
            name: "Deadlift", startedAt: now.addingTimeInterval(-18 * 60), setsDone: 4, setsTotal: 13,
            exerciseID: "deadlift", exercise: "Deadlift", setText: "Set 2 of 3", figure: "315 × 5")
        let done = WidgetSnapshot.Done(name: "Upper", detail: "13 sets · 44 min", topSet: nil)
        let state = TodayState(
            snapshot(next: session(on: "2026-12-09"), running: running, done: done), now: now, calendar: calendar)
        #expect(state.eyebrow(now: now) == "In progress · 18 min")
        #expect(state.detail(now: now) == "4 of 13 sets")
        #expect(state.inline(now: now) == "Deadlift · Set 2 of 3")
    }

    @Test func doneTodayBeatsTheNextPlan() {
        let done = WidgetSnapshot.Done(name: "Deadlift", detail: "13 sets · 44 min", topSet: "315 × 5")
        let state = TodayState(snapshot(next: session(on: "2026-12-11"), done: done), now: now, calendar: calendar)
        #expect(state == .done(done))
        #expect(state.eyebrow(now: now) == "Done today")
    }

    @Test func withoutAPlanItSaysWhatToDo() {
        #expect(TodayState(snapshot(finished: "Strength starter"), now: now) == .finished("Strength starter"))
        let none = TodayState(snapshot(), now: now)
        #expect(none == .noProgram)
        #expect(none.title == "Ask your AI for a program")
    }
}
