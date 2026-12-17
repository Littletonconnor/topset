import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Lift bests: records now against a year ago")
struct LiftBestsTests {
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func day(_ daysAgo: Int) -> Date { now.addingTimeInterval(-Double(daysAgo) * 86_400) }

    func set(_ load: Double, _ reps: Int) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: 8)
    }

    func history(_ sessions: [(Int, [SetInput])]) -> ExerciseHistory {
        ExerciseHistory(sessions.map { (id: "s\($0.0)", date: day($0.0), sets: $0.1) }, traits: traits)
    }

    @Test("no history: no top, no rows")
    func empty() {
        let bests = LiftBests(ExerciseHistory(sessions: []), now: now)
        #expect(bests.top == nil)
        #expect(bests.rows.isEmpty)
        #expect(bests.next == nil)
    }

    @Test("two sessions: one row per exact rep count, all new, no year-ago")
    func twoSessions() {
        let bests = LiftBests(
            history([(14, [set(250, 5), set(245, 5)]), (7, [set(265, 7), set(225, 8), set(225, 8)])]), now: now)
        let reps = bests.rows.map { $0.reps }
        let allNew = bests.rows.allSatisfy { $0.isNew }
        let noYearAgo = bests.rows.allSatisfy { $0.yearAgoLb == nil }
        #expect(reps == [5, 7, 8])
        #expect(allNew)
        #expect(noYearAgo)
        #expect(bests.top?.heaviestLb == 265)
        #expect(bests.top?.sessions == 2)
        #expect(bests.yearText == nil)
        #expect(bests.next == LiftBests.Next(loadLb: 265, reps: 8, bestLb: 225))
    }

    @Test("a year of training: the gain at each rep count against a year ago")
    func yearAgo() {
        let bests = LiftBests(
            history([(400, [set(295, 5), set(285, 8)]), (10, [set(335, 5), set(325, 8)])]), now: now)
        let yearAgo = bests.rows.map { $0.yearAgoLb }
        #expect(yearAgo == [295, 285])
        #expect(bests.yearText?.hasPrefix("Up 40") == true)
    }

    @Test("how heavy, how often counts working sets at each top weight, heaviest first")
    func weights() {
        let bests = LiftBests(
            history([(14, [set(325, 8), set(285, 8)]), (7, [set(335, 6), set(285, 8)])]), now: now)
        let loads = bests.weights.map { $0.loadLb }
        #expect(loads == [335, 325, 285])
        #expect(bests.weights.last?.sets == 2)
    }
}
