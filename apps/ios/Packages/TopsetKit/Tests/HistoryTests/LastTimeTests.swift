import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Last time")
struct LastTimeTests {
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    func set(_ load: Double?, _ reps: Int) -> SetInput { SetInput(type: .working, loadLb: load, reps: reps, rpe: 8) }

    @Test("nothing before the first workout")
    func empty() {
        #expect(LastTime(ExerciseHistory(sessions: []), exerciseID: "") == nil)
    }

    @Test("the latest workout, one line per weight with each set's RPE")
    func latest() {
        let history = ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [set(250, 5)]),
                (id: "b", date: day(7), sets: [set(265, 7), set(225, 8), set(225, 8), set(225, 8)]),
            ], traits: traits)
        let last = LastTime(history, exerciseID: "")
        #expect(last?.date == day(7))
        #expect(last?.line.groups.map(\.figures) == ["7", "8, 8, 8"])
        #expect(last?.line.rpe == "RPE 8, 8, 8, 8")
    }

    @Test("a set with no weight reads as body weight")
    func bodyweight() {
        let history = ExerciseHistory(
            [(id: "a", date: day(0), sets: [set(nil, 8)])],
            traits: ExerciseTraits(tracking: .reps, loadingType: .bodyweight, laterality: .bilateral))
        #expect(LastTime(history, exerciseID: "")?.line.groups.first?.load == "BW")
    }
}
