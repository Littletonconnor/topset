import Foundation
import Store
import Testing
import Training

@testable import History

@Suite("Lift records")
struct LiftRecordsTests {
    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }
    func set(_ load: Double, _ reps: Int, rpe: Double = 8) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: rpe)
    }
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    @Test("best estimate, heaviest set and most reps; new when set in the latest session")
    func three() {
        let history = ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [set(85, 10)]),
                (id: "b", date: day(7), sets: [set(100, 6), set(100, 5, rpe: 9)]),
            ], traits: traits)
        let cells = LiftRecords(history).cells
        #expect(cells.map(\.title) == ["Best est. max", "Heaviest set", "Most reps"])
        #expect(cells.map(\.value) == ["127", "100 × 6", "85 × 10"])
        #expect(cells.map(\.isNew) == [true, true, false])
    }

    @Test("a record tied later stays with the first time it was set")
    func ties() {
        let history = ExerciseHistory(
            [(id: "a", date: day(0), sets: [set(100, 6)]), (id: "b", date: day(7), sets: [set(100, 6)])],
            traits: traits)
        let cells = LiftRecords(history).cells
        #expect(cells.allSatisfy { !$0.isNew })
    }
}
