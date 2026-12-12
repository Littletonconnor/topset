import Testing
import Training

@testable import History

@Suite("Month summary")
struct MonthSummaryTests {
    @Test("the top set is the heaviest, then the most reps at that weight")
    func topSet() {
        let sets = [
            MonthSummary.LoggedSet(name: "Back Squat", loadLb: 255, reps: 6),
            MonthSummary.LoggedSet(name: "Back Squat", loadLb: 260, reps: 3),
            MonthSummary.LoggedSet(name: "Back Squat", loadLb: 260, reps: 4),
            MonthSummary.LoggedSet(name: "Leg Press", loadLb: 0, reps: 12),
        ]
        #expect(MonthSummary.topSet(sets) == "Back Squat 260 × 4")
    }

    @Test("no weighted set means no top set")
    func noTopSet() {
        #expect(MonthSummary.topSet([MonthSummary.LoggedSet(name: "Plank", loadLb: 0, reps: 1)]) == nil)
    }

    @Test("the detail line gives length, sets and volume")
    func detail() {
        let figures = WorkoutFigures(durationSeconds: 52 * 60 + 10, tonnageLb: 20_900, workingSets: 15)
        #expect(MonthSummary.detail(figures) == "52 min · 15 sets · 20.9k lb")
        let imported = WorkoutFigures(durationSeconds: 0, tonnageLb: 0, workingSets: 1)
        #expect(MonthSummary.detail(imported) == "1 set")
    }
}
