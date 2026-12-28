import Foundation
import Testing

@testable import Programs
@testable import Store
@testable import Training

@MainActor
@Suite("The week's goals row")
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

    private func words(_ goals: [WeeklyCheckIn.GoalLine], isLatest: Bool = true) -> WeekGoalWords? {
        var week = WeeklyCheckIn(
            programID: "prg_1", programName: "Upper Lower", week: 3, weeks: 6,
            firstDay: .now.addingTimeInterval(-3 * 86_400), lastDay: .now.addingTimeInterval(3 * 86_400), daysDone: 4,
            daysPlanned: 4, goals: goals, muscles: [])
        week.isLatest = isLatest
        return WeekGoalWords(week)
    }

    @Test("no goal with a set to judge it by has no row")
    func none() {
        #expect(words([]) == nil)
    }

    @Test("it counts the goals on pace and names the one that isn't")
    func behind() {
        let row = words([line("Squat", .onPace), line("Row", .ahead), line("Press", .flat)])
        #expect(row?.title == "2 of 3 on pace")
        #expect(row?.detail == "Press is behind")
        #expect(words([line("Row", .behind), line("Press", .flat)])?.detail == "Row and Press are behind")
    }

    @Test("with none behind it names the closest one")
    func closest() {
        let row = words([line("Squat", .onPace, toGo: 15), line("Row", .onPace, toGo: 5)])
        #expect(row?.title == "2 of 2 on pace")
        #expect(row?.detail == "Row has \(loadLabel(5)) to go")
    }

    @Test("a goal hit this week leads; one hit earlier only counts")
    func hit() {
        let row = words([line("Bench", .reached, hitOn: .now), line("Press", .behind)])
        #expect(row?.title == "Bench goal hit")
        #expect(row?.detail == "200 × 5. Set the next one.")
        #expect(words([line("Bench", .reached, hitOn: .now)], isLatest: false)?.detail == "200 × 5")
        let before = words([line("Bench", .reached, hitOn: .now.addingTimeInterval(-9 * 86_400))])
        #expect(before?.title == "1 of 1 on pace")
        #expect(before?.detail == "Every goal hit")
    }
}
