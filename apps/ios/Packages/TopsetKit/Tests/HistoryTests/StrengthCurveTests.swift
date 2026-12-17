import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Strength curve: the best at each rep count, against a point back")
struct StrengthCurveTests {
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func day(_ daysAgo: Int) -> Date { now.addingTimeInterval(-Double(daysAgo) * 86_400) }

    func set(_ load: Double, _ reps: Int) -> SetInput {
        SetInput(type: .working, loadLb: load, reps: reps, rpe: 8)
    }

    func history(_ sessions: [(Int, [SetInput])]) -> ExerciseHistory {
        ExerciseHistory(sessions.map { (id: "s\($0.0)", date: day($0.0), sets: $0.1) }, traits: traits)
    }

    @Test("no history: no bests, no comparison, no next record")
    func empty() {
        let curve = StrengthCurve(ExerciseHistory(sessions: []), now: now)
        #expect(curve.bests.isEmpty)
        #expect(curve.options.isEmpty)
        #expect(curve.next == nil)
        #expect(curve.estMaxLb == nil)
    }

    @Test("two sessions: a best per rep count done, none new, only First to compare with")
    func twoSessions() {
        let curve = StrengthCurve(
            history([(14, [set(250, 5), set(245, 5)]), (7, [set(265, 7), set(225, 8), set(225, 8)])]), now: now)
        let reps = curve.bests.map { $0.reps }
        let anyNew = curve.bests.contains { $0.isNew }
        #expect(reps == [5, 7, 8])
        #expect(!anyNew)
        #expect(curve.options.isEmpty)
        #expect(curve.next == StrengthCurve.Next(loadLb: 265, reps: 8, bestLb: 225))
        #expect(curve.weights.first?.loadLb == 265)
    }

    @Test("a year back: the grey line and the sentence compare each rep count")
    func yearAgo() {
        let curve = StrengthCurve(
            history([(400, [set(295, 5), set(285, 7)]), (10, [set(335, 5), set(325, 7)])]), now: now)
        let then = curve.then[.year]
        let loads = then?.points.map { $0.loadLb }
        #expect(curve.options.contains(.year))
        #expect(curve.defaultCompare == .year)
        #expect(loads == [295, 285])
        #expect(then?.up == true)
        #expect(curve.bests.allSatisfy { $0.isNew })
    }

    @Test("the predicted curve meets the left edge at the est. max")
    func predicted() {
        let curve = StrengthCurve(history([(7, [set(300, 5)])]), now: now)
        let first = curve.predicted.first
        #expect(first?.reps == 1)
        #expect(curve.predicted.count == StrengthCurve.reps.count)
        #expect(first?.loadLb == curve.estMaxLb)
        #expect((curve.predicted.last?.loadLb ?? 0) < (curve.estMaxLb ?? 0))
    }
}
