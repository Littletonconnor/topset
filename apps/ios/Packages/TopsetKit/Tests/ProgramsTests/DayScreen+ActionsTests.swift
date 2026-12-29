import Contracts
import Testing

@testable import Programs

@Suite("A day's change, in one line")
struct DayScreenActionsTests {
    private let day = ProgramDay(
        dayKey: "lower", name: "Lower", weekday: .wed,
        prescriptions: [
            Prescription(
                slotKey: "lower.1", exerciseID: "pull-up", sets: 3, reps: WireRange(min: 6, max: 8), target: .rpe)
        ])

    @Test("a whole-day change reads as what it is for the day")
    func wholeDay() {
        #expect(DayScreen.summary(of: [.skipDay], in: day) == "Rest day")
        #expect(
            DayScreen.summary(of: [.scaleLoad(slotKey: nil, pct: -10), .changeSets(slotKey: nil, delta: -1)], in: day)
                == "Lighter day")
        #expect(DayScreen.summary(of: [.moveDay(to: "2026-12-18")], in: day).hasPrefix("Moved to "))
    }

    @Test("the line over the name says when it is and how far through the program")
    func eyebrow() {
        #expect(DayScreen.eyebrow("Today", week: 4, of: 6, .usual) == "Today · week 4 of 6")
        #expect(DayScreen.eyebrow(nil, week: 6, of: 6, .deload) == "Week 6 of 6 · deload")
        #expect(DayScreen.eyebrow("Friday", week: 2, of: 6, .easy) == "Friday · easy week")
    }

    @Test("the line under it counts the lifts this week runs, or says the day rests")
    func detail() {
        let planned = DayScreen.detail(DayWeek(day: day, deload: nil, changes: []), of: day)
        #expect(planned.hasPrefix("1 lift, about "))
        #expect(planned.hasSuffix(" min"))
        #expect(
            DayScreen.detail(DayWeek(day: day, deload: nil, changes: [.skipDay]), of: day) == "Rest day this week")
    }

    @Test("a change to one exercise keeps the change log's words")
    func oneExercise() {
        let summary = DayScreen.summary(of: [.swapExercise(slotKey: "lower.1", exerciseID: "lat-pulldown")], in: day)
        #expect(summary.contains("→"))
    }
}
