import DesignSystem
import Foundation
import Store
import Testing
import Training

@testable import Logging

@Suite("Workout complete: the week and milestones")
struct WorkoutSummaryTextWeekTests {
    let monday = Date(timeIntervalSince1970: 1_797_206_400)  // Mon 14 Dec 2026, 00:00 UTC

    /// A week whose day `today` (0 = Monday) is today, lifting `lifted` and planning `planned`.
    func week(today: Int, lifted: Set<Int>, planned: Set<Int>?, deload: Bool = false) -> FinishWeek {
        let days = (0..<7).map { index in
            FinishWeek.Day(
                date: monday.addingTimeInterval(Double(index) * 86_400), letter: "MTWTFSS".map(String.init)[index],
                isToday: index == today, lifted: lifted.contains(index), planned: planned?.contains(index) ?? false)
        }
        return FinishWeek(days: days, planned: planned?.count, deload: deload, lifetime: 40)
    }

    private func result() -> WorkoutResult {
        WorkoutResult(
            workoutID: "w", name: "Lower B", startedAt: .now,
            figures: WorkoutFigures(durationSeconds: 3130, tonnageLb: 0, workingSets: 14), bests: [], nextTimes: [])
    }

    @Test("an ordinary day leads with the week: days lifted of days planned, and what closes it")
    func ordinary() {
        let text = WorkoutSummaryText.week(week(today: 3, lifted: [0, 1, 3], planned: [0, 1, 3, 5]))
        #expect(text.short == "3 of 4 days")
        #expect(text.days.filter(\.past).count == 3)
        #expect(text.days.filter(\.lifted).count == 3)
        #expect(text.line?.hasPrefix("One more on ") == true)
        #expect(text.line?.hasSuffix(" closes the week.") == true)
        let summary = WorkoutSummaryText.Summary(
            result(), week: week(today: 3, lifted: [0, 1, 3], planned: [0, 1, 3, 5]))
        #expect(summary.moment == nil)
        #expect(summary.week?.short == "3 of 4 days")
    }

    @Test("a full plan says the week is done; a deload says it is lighter on purpose")
    func doneAndDeload() {
        let done = WorkoutSummaryText.week(week(today: 5, lifted: [0, 1, 3, 5], planned: [0, 1, 3, 5]))
        #expect(done.line == "Week done.")
        #expect(done.short == "4 of 4 · done")
        let deload = WorkoutSummaryText.week(week(today: 1, lifted: [0, 1], planned: [0, 1, 3], deload: true))
        #expect(deload.line == "Deload day 2 of 3. Lighter on purpose.")
    }

    @Test("a day past the plan never pads the count past it")
    func pastThePlan() {
        let extra = WorkoutSummaryText.week(week(today: 6, lifted: [0, 1, 3, 5, 6], planned: [0, 1, 3, 5]))
        #expect(extra.short == "4 of 4 · done")
        #expect(extra.line == "Week done.")
    }

    @Test("without a program the week counts days, with no target and no line")
    func noProgram() {
        let text = WorkoutSummaryText.week(week(today: 2, lifted: [0, 2], planned: nil))
        #expect(text.short == "2 days this week")
        #expect(text.line == nil)
    }

    @Test("workout 100 is a milestone with the next one to aim for, and the count leads the meta line")
    func milestone() {
        let base = week(today: 0, lifted: [0], planned: [0])
        let hundred = FinishWeek(days: base.days, planned: base.planned, deload: false, lifetime: 100)
        let summary = WorkoutSummaryText.Summary(result(), week: hundred)
        #expect(
            summary.moment
                == .init(kind: .milestone, title: "100 workouts", lines: ["Next: 250."], picture: .plate(100)))
        #expect(summary.meta.hasPrefix("Workout 100 · "))
        #expect(WorkoutSummaryText.milestone(99) == nil)
    }
}

extension WorkoutSummaryTextWeekTests {
    @Test("the next workout is named with its day, or alone on any days")
    func nextWorkout() {
        let next = FinishWeek.NextWorkout(name: "Lower A", date: monday.addingTimeInterval(2.5 * 86_400))
        #expect(WorkoutSummaryText.nextWorkout(next).hasPrefix("Next: Lower A, "))
        #expect(WorkoutSummaryText.nextWorkout(.init(name: "Lower A", date: nil)) == "Next: Lower A")
        let base = week(today: 0, lifted: [0], planned: [0, 2])
        #expect(WorkoutSummaryText.week(base).next == nil)
        let named = FinishWeek(days: base.days, planned: 2, deload: false, lifetime: 4, next: next)
        #expect(WorkoutSummaryText.week(named).next?.hasPrefix("Next: Lower A, ") == true)
    }
}
