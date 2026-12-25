import Foundation
import Store
import Testing
import Training

@testable import History

@Suite("Lift records")
struct LiftRecordsTests {
    private func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }
    private func hold(_ seconds: Double) -> SetInput {
        SetInput(type: .working, loadLb: nil, reps: nil, rpe: nil, durationS: seconds)
    }
    private let plank = ExerciseTraits(tracking: .time, loadingType: .bodyweight, laterality: .bilateral)

    @Test("a hold's longest and most in a day are new when set in the latest session, and tied later stay old")
    func holds() {
        let history = ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [hold(65)]),
                (id: "b", date: day(7), sets: [hold(65), hold(50)]),
            ], traits: plank)
        let cells = LiftRecords(history, tracking: .time).cells
        #expect(cells.map(\.value) == ["1:05", "1:55", "2"])
        #expect(cells.map(\.isNew) == [false, true, false])
    }

    @Test("a lift in reps has none")
    func reps() {
        let bench = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        let set = SetInput(type: .working, loadLb: 100, reps: 6, rpe: 8)
        let history = ExerciseHistory([(id: "a", date: day(0), sets: [set])], traits: bench)
        #expect(LiftRecords(history).cells.isEmpty)
    }
}
