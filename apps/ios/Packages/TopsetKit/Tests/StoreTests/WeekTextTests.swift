import Foundation
import Testing

@testable import Store
@testable import Training

@Suite("A week in words")
struct WeekTextTests {
    private func week(program: String = "prg_1", done: Int = 4) -> WeeklyCheckIn {
        let monday = DateComponents(calendar: .iso, year: 2026, month: 12, day: 14).date ?? .now
        return WeeklyCheckIn(
            programID: program, programName: "Upper Lower", week: 3, weeks: 6, firstDay: monday,
            lastDay: monday.addingTimeInterval(6 * 86_400), daysDone: done, daysPlanned: program.isEmpty ? 0 : 4,
            goals: [], muscles: [])
    }

    private func result(_ id: String, now: Double = 255, goal: GoalStatus? = nil) -> WeeklyCheckIn.LiftResult {
        .init(
            exerciseID: id, name: Catalog.name(id), start: GoalSet(loadLb: 250, reps: 5),
            now: GoalSet(loadLb: now, reps: 5),
            goal: goal.map {
                BlockGoalProgress(
                    status: $0, now: GoalSet(loadLb: now, reps: 5), toGoLb: 0, share: 1, weeksBehind: 0,
                    projected: nil)
            })
    }

    private func stuck() -> CoachAdvice {
        var answer = CoachAnswer(kind: .moreSets, key: "more_sets:quads")
        answer.group = .quads
        answer.exerciseId = "back-squat"
        answer.set = GoalSet(loadLb: 250, reps: 5)
        answer.weeks = 3
        return CoachAdvice(answer, fix: CoachFix(.addSets(2)))
    }

    @Test("a week leads with the lifts that went up, else with what was done")
    func headline() {
        var week = week()
        #expect(WeekText.headline(week) == "Every workout done")
        #expect(WeekText.headline(self.week(done: 2)) == "Week 3 is over")
        week.gains = [result("back-squat")]
        #expect(WeekText.headline(week) == "1 lift went up")
        week.gains.append(result("barbell-row"))
        #expect(WeekText.headline(week) == "2 lifts went up")
        #expect(WeekText.lift(week) == "back-squat")
    }

    @Test("a stuck lift leads unless most of the news is good")
    func stuckLift() {
        var week = week()
        week.advice = stuck()
        week.gains = [result("barbell-row")]
        #expect(WeekText.headline(week) == "Back Squat is stuck")
        #expect(WeekText.lift(week) == "back-squat")
        week.gains.append(result("barbell-bench-press"))
        #expect(WeekText.headline(week) == "2 lifts went up")
        #expect(WeekText.lift(week) == "barbell-row")
    }

    @Test("the week's first page says what went up, and leaves the fix to its own page")
    func opening() {
        var week = week()
        week.advice = stuck()
        #expect(WeekText.opening(week) == "Back Squat is stuck")
        week.gains = [result("barbell-row")]
        #expect(WeekText.opening(week) == "1 lift went up")
        week.gains = []
        week.advice?.answer.set = nil
        #expect(WeekText.opening(week) == "Every workout done")
        #expect(WeekText.done(week) == "4 of 4 workouts done")
    }

    @Test("a program is done once every workout is")
    func ending() {
        var week = week()
        week.total = .init(done: 23, planned: 24)
        #expect(WeekText.ending(week) == "Week 3 of 6")
        week.total?.done = 24
        #expect(WeekText.ending(week) == "Upper Lower is done")
    }

    @Test("the last week says how many goals were hit, else what went up since the start")
    func lastWeek() {
        var week = week()
        week.nextBlock = BlockCheckIn(
            programID: "prg_1", programName: "Upper Lower", weeks: 6, endsOn: .now, startsOn: .now)
        week.total = .init(done: 23, planned: 24)
        week.results = [result("back-squat", goal: .behind), result("barbell-row", now: 250, goal: .flat)]
        #expect(WeekText.title(week) == "What’s next?")
        #expect(WeekText.workouts(week) == "23 of 24 workouts")
        #expect(WeekText.headline(week) == "1 lift went up")
        week.results.append(result("deadlift", goal: .reached))
        #expect(WeekText.headline(week) == "1 of 3 goals hit")
    }

    @Test("with no program a week goes by its dates and counts its runs")
    func noProgram() {
        var week = week(program: "", done: 2)
        #expect(WeekText.title(week) == "How your week went")
        #expect(WeekText.span(week) == "Dec 14 to 20")
        #expect(WeekText.workouts(week) == "2 workouts")
        week.runs = 1
        #expect(WeekText.workouts(week) == "2 workouts, 1 run")
        #expect(WeekText.span(self.week()) == "Week 3 of 6")
    }
}
