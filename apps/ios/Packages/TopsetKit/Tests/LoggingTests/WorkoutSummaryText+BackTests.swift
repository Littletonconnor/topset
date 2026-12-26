import Foundation
import Store
import Testing
import Training

@testable import Logging

/// The first workout after weeks away.
extension WorkoutSummaryTextWinsTests {
    private func set(_ load: Double, _ reps: Int) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: 8)
    }

    private func back(_ today: SetInput, was: SetInput) -> WorkoutSummaryText.Back? {
        var workout = result([lift("Leg Press", sets: [today], last: [was])])
        workout.daysAway = 44
        return WorkoutSummaryText.back(workout)
    }

    @Test("it names how long the lifter was away and what a lift kept")
    func afterWeeksAway() {
        let found = back(set(165, 11), was: set(170, 11))
        #expect(found?.eyebrow == "After 6 weeks away")
        #expect(found?.lifts.first?.title == "Leg Press \(loadText(165)) × 11")
        #expect(found?.lifts.first?.detail == "\(loadLabel(5)) lighter than before the break, same reps")
    }

    @Test("reps read in words when the weight is where it was")
    func reps() {
        #expect(back(set(165, 11), was: set(165, 11))?.lifts.first?.detail == "The same as before the break")
        #expect(back(set(165, 10), was: set(165, 11))?.lifts.first?.detail == "1 rep fewer than before the break")
        #expect(back(set(0, 1), was: set(0, 1))?.lifts.first?.title == "Leg Press 1 rep")
        #expect(back(set(165, 13), was: set(165, 11))?.lifts.first?.detail == "2 reps more than before the break")
    }

    @Test("any other day has none")
    func ordinary() {
        #expect(WorkoutSummaryText.back(result([lift("Row", sets: [set(100, 8)], last: [])])) == nil)
    }
}
