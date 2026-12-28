import Foundation
import Testing

@testable import Programs
@testable import Store
@testable import Training

@MainActor
@Suite("What to do next week")
struct NextWeekWordsTests {
    private func week(done: Int = 4, program: String = "prg_1") -> WeeklyCheckIn {
        WeeklyCheckIn(
            programID: program, programName: "Upper Lower", week: 3, weeks: 6, firstDay: .now, lastDay: .now,
            daysDone: done, daysPlanned: program.isEmpty ? 0 : 4, goals: [], muscles: [])
    }

    private let gain = WeeklyCheckIn.LiftResult(
        exerciseID: "back-squat", name: "Back Squat", start: GoalSet(loadLb: 250, reps: 5),
        now: GoalSet(loadLb: 255, reps: 5))

    @Test("lifts that went up change nothing")
    func working() {
        var week = week()
        week.gains = [gain]
        #expect(NextWeekWords(week).title == "Change nothing")
        #expect(NextWeekWords(week).isGood)
    }

    @Test("missed workouts come before anything else, and a lighter week before those")
    func missed() {
        var week = week(done: 2)
        week.gains = [gain]
        #expect(NextWeekWords(week).title == "Get all 4 workouts in")
        week.isNextLighter = true
        #expect(NextWeekWords(week).title == "A lighter week")
    }

    @Test("with no program it names the muscle left out")
    func leftOut() {
        var week = week(done: 2, program: "")
        #expect(NextWeekWords(week).title == "Do it again")
        week.leftOut = .init(group: .back, trained: .chest, sets: 9)
        #expect(NextWeekWords(week).title == "Train your back too")
        #expect(NextWeekWords(week).detail == "9 sets for chest this week, none for back")
        #expect(NextWeekWords(week).lift == "barbell-row")
    }
}
