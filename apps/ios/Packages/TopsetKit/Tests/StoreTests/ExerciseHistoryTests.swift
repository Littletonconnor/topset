import Foundation
import Testing
import Training

@testable import Store

@Suite("Exercise history")
struct ExerciseHistoryTests {
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    func set(_ load: Double, _ reps: Int, rpe: Double? = nil, warmup: Bool = false) -> SetInput {
        SetInput(type: warmup ? .warmup : .working, loadLb: load, reps: reps, rpe: rpe)
    }

    var history: ExerciseHistory {
        ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [set(95, 5, warmup: true), set(180, 10, rpe: 9), set(180, 9, rpe: 9)]),
                (id: "b", date: day(7), sets: [set(185, 7, rpe: 8.5), set(185, 7, rpe: 8.5)]),
                (id: "c", date: day(14), sets: [set(185, 8, rpe: 8), set(185, 8, rpe: 8), set(185, 8, rpe: 8)]),
            ], traits: traits)
    }

    @Test("sessions are newest first, with the best set and its estimate")
    func sessions() {
        let latest = history.latest
        #expect(latest?.id == "c")
        // 185 × (8 + 2 RIR) / 30 → 246.67 → 247.
        #expect(latest?.e1rmLb == 247)
        #expect(latest?.bestSetText == "185 × 8 @ 8")
        #expect(latest?.text == "185 × 8, 8, 8 @ 8")
        #expect(history.sessions.last?.tonnageLb == 3420)
    }

    @Test("points run oldest first inside the window, and change is last minus first")
    func points() {
        #expect(history.points(.topSet, since: day(0)).map(\.value) == [180, 185, 185])
        #expect(history.points(.e1rm, since: day(7)).count == 2)
        #expect(history.change(.topSet, since: day(0)) == 5)
        #expect(history.change(.topSet, since: day(14)) == nil)
    }

    @Test("rep maxes take the heaviest load for at least that many reps, warm-ups aside")
    func repMaxes() {
        let maxes = history.repMaxes([1, 8, 10, 12])
        #expect(maxes.map(\.loadLb) == [185, 185, 180])
        #expect(maxes.map(\.reps) == [1, 8, 10])
    }
}
