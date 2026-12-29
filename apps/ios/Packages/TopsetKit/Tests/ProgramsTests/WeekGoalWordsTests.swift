import Foundation
import Testing

@testable import Programs
@testable import Store
@testable import Training

@MainActor
@Suite("The week's goals")
struct WeekGoalWordsTests {
    private func line(_ name: String, _ status: GoalStatus, toGo: Double = 10, hitOn: Date? = nil)
        -> WeeklyCheckIn.GoalLine
    {
        let progress = BlockGoalProgress(
            status: status, now: GoalSet(loadLb: 195, reps: 5), toGoLb: toGo, share: 0.5, weeksBehind: 0,
            projected: nil)
        return .init(
            goalID: name, exerciseID: name, name: name, goal: GoalSet(loadLb: 200, reps: 5), progress: progress,
            next: nil, hitOn: hitOn)
    }

    private func words(_ goals: [WeeklyCheckIn.GoalLine]) -> WeekGoalWords? {
        let week = WeeklyCheckIn(
            programID: "prg_1", programName: "Upper Lower", week: 3, weeks: 6,
            firstDay: .now.addingTimeInterval(-3 * 86_400), lastDay: .now.addingTimeInterval(3 * 86_400), daysDone: 4,
            daysPlanned: 4, goals: goals, muscles: [])
        return WeekGoalWords(week)
    }

    @Test("no goal with a set to judge it by has no page")
    func none() {
        #expect(words([]) == nil)
    }

    @Test("it counts the goals on pace")
    func onPace() {
        let row = words([line("Squat", .onPace), line("Row", .ahead), line("Press", .flat)])
        #expect(row?.title == "2 of 3 on pace")
        #expect(row?.hit == nil)
    }

    @Test("a goal hit this week leads; one hit earlier only counts")
    func hit() {
        let row = words([line("Bench", .reached, hitOn: .now), line("Press", .behind)])
        #expect(row?.title == "Bench goal hit")
        #expect(row?.hit == "200 × 5")
        let two = words([line("Bench", .reached, hitOn: .now), line("Row", .reached, hitOn: .now)])
        #expect(two?.title == "2 goals hit")
        #expect(two?.hit == "Bench and Row")
        let before = words([line("Bench", .reached, hitOn: .now.addingTimeInterval(-9 * 86_400))])
        #expect(before?.title == "1 of 1 on pace")
    }
}
