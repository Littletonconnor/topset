import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Reps at your weights: the most reps at each weight, session by session")
struct RepsAtWeightTests {
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func day(_ daysAgo: Int) -> Date { now.addingTimeInterval(-Double(daysAgo) * 86_400) }

    func set(_ load: Double, _ reps: Int, warmup: Bool = false) -> SetInput {
        SetInput(type: warmup ? .warmup : .working, loadLb: load, reps: reps, rpe: 8)
    }

    func history(_ sessions: [(daysAgo: Int, sets: [SetInput])]) -> ExerciseHistory {
        ExerciseHistory(sessions.map { (id: "s\($0.daysAgo)", date: day($0.daysAgo), sets: $0.sets) }, traits: traits)
    }

    @Test("no history: no weights")
    func empty() {
        #expect(RepsAtWeight(ExerciseHistory(sessions: []), now: now).weights.isEmpty)
    }

    @Test("the three weights with the most sets, heaviest first; warm-ups and old sessions don't count")
    func weights() {
        let reps = RepsAtWeight(
            history([
                (300, [set(405, 1), set(405, 1), set(405, 1), set(405, 1)]),
                (10, [set(135, 5, warmup: true), set(335, 5), set(325, 8), set(325, 8), set(315, 8)]),
                (3, [set(135, 5, warmup: true), set(335, 7), set(325, 8), set(315, 9), set(225, 10)]),
            ]), now: now)
        #expect(reps.weights.map(\.loadLb) == [335, 325, 315])
        #expect(reps.defaultWeight == 335)
    }

    @Test("each session counts its most reps at the weight, and the change reads in reps")
    func line() throws {
        let reps = RepsAtWeight(
            history([
                (60, [set(335, 4), set(335, 3)]),
                (30, [set(335, 6), set(335, 5)]),
                (2, [set(335, 7), set(335, 7)]),
            ]), now: now)
        let weight = try #require(reps.weights.first)
        #expect(weight.points.map(\.reps) == [4, 6, 7])
        #expect(weight.latest == 7)
        #expect(weight.change == 3)
        #expect(weight.changeText?.up == true)
        #expect(weight.changeText?.text.hasPrefix("3 more reps than in ") == true)
    }

    @Test("one session has no change; fewer reps read without an arrow")
    func change() {
        let one = RepsAtWeight(history([(2, [set(225, 8)])]), now: now)
        #expect(one.weights.first?.changeText == nil)
        let fewer = RepsAtWeight(history([(20, [set(225, 8)]), (2, [set(225, 7)])]), now: now)
        #expect(fewer.weights.first?.changeText?.up == false)
        #expect(fewer.weights.first?.changeText?.text.hasPrefix("1 fewer rep than in ") == true)
    }
}
