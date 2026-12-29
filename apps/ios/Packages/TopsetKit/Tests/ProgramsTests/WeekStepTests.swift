import Foundation
import Testing

@testable import Programs
@testable import Store
@testable import Training

@MainActor
@Suite("The week's pages")
struct WeekStepTests {
    private func made(goals: Bool = false) -> WeeklyCheckIn {
        let progress = BlockGoalProgress(
            status: .onPace, now: GoalSet(loadLb: 195, reps: 5), toGoLb: 5, share: 0.5, weeksBehind: 0, projected: nil)
        return WeeklyCheckIn(
            programID: "prg_1", programName: "Upper Lower", week: 3, weeks: 6, firstDay: .now, lastDay: .now,
            daysDone: 4, daysPlanned: 4,
            goals: goals
                ? [
                    .init(
                        goalID: "g", exerciseID: "deadlift", name: "Deadlift", goal: GoalSet(loadLb: 200, reps: 5),
                        progress: progress, next: nil, hitOn: nil)
                ] : [], muscles: [])
    }

    @Test("a week is what went up, the goals and next week, and leaves out a page with nothing on it")
    func week() {
        #expect(WeekStep.list(made(goals: true), canChange: true, asksMaxes: false) == [.week, .goals, .next])
        #expect(WeekStep.list(made(), canChange: true, asksMaxes: false) == [.week, .next])
        #expect(WeekStep.list(made(goals: true), canChange: false, asksMaxes: false) == [.week, .goals])
    }

    @Test("a program's last week opens on its results and ends on what's next")
    func last() {
        var week = made(goals: true)
        week.nextBlock = BlockCheckIn(
            programID: "prg_1", programName: "Upper Lower", weeks: 6, endsOn: .now, startsOn: .now)
        #expect(WeekStep.list(week, canChange: true, asksMaxes: false) == [.results, .next])
        #expect(WeekStep.list(week, canChange: true, asksMaxes: true) == [.results, .maxes, .next])
        #expect(WeekStep.next.opens(week) == "What’s next?")
    }

    @Test("next week is this week once it is under way")
    func underWay() {
        var week = made()
        #expect(WeekStep.next.opens(week) == "Next week")
        week.isNextUnderWay = true
        #expect(WeekStep.next.opens(week) == "This week")
    }
}
