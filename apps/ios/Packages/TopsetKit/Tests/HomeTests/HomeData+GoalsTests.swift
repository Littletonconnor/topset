import Contracts
import Foundation
import Testing
import Training

@testable import Home
@testable import Store

@MainActor
@Suite("The goal Today shows")
struct HomeDataGoalsTests {
    private let now = Date(timeIntervalSince1970: 1_797_271_200)
    private let program = Store.Program(
        id: "prg_1", name: "Strength", goal: .strength, origin: "lifter", startedOn: "2026-12-07")

    private func programGoal(_ id: String, _ load: Double, of programID: String = "prg_1") -> LifterGoal {
        LifterGoal(
            target: .init(
                kind: LifterGoalRecord.Target.liftSet, exerciseID: id, loadLb: load, reps: 5, programID: programID),
            by: nil, at: now)
    }

    private func own(_ id: String?, _ load: Double) -> LifterGoal {
        LifterGoal(
            target: .init(kind: id == nil ? "bodyweight" : "e1rm", exerciseID: id, loadLb: load), by: nil, at: now)
    }

    private func shown(_ goals: [LifterGoal], weight: WeightGoal? = nil, maxes: [String: Double]) -> GoalProgress? {
        var inputs = HomeData.Inputs(
            workouts: [], loggedSets: [:], totalWorkouts: 0, stats: [], program: program, health: [], goals: goals)
        inputs.weightGoal = weight.map { WeightTrailRead($0, days: []) }
        let lifts = maxes.map { id, max in
            (id, HomeData.Lift(exerciseID: id, name: id, e1rmLb: max, points: [max], asOf: now))
        }
        return HomeData.goal(inputs, lifts: Dictionary(uniqueKeysWithValues: lifts), bodyweights: [])
    }

    @Test("the running program's closest goal comes first, against what the lift is worth at those reps")
    func closest() throws {
        let goals = [
            programGoal("back-squat", 400), programGoal("deadlift", 315), programGoal("overhead-press", 1, of: "old"),
        ]
        let goal = try #require(shown(goals, maxes: ["back-squat": 300, "deadlift": 350]))
        #expect(goal.source == .program)
        #expect(goal.exerciseID == "deadlift")
        #expect(goal.reps == 5)
        #expect(goal.currentLb == BlockGoals.setAt(350, reps: 5, stepLb: 5).loadLb)
        #expect(!goal.reached)
    }

    @Test("a reached goal makes way for the next one, and shows once nothing is left")
    func reached() throws {
        let goals = [programGoal("deadlift", 200), programGoal("back-squat", 400)]
        let maxes = ["back-squat": 300.0, "deadlift": 350]
        #expect(shown(goals, maxes: maxes)?.exerciseID == "back-squat")
        let last = try #require(shown([goals[0]], maxes: maxes))
        #expect(last.reached)
    }

    @Test("Body's weight goal stands before one kept from an older version, and replaces its body weight")
    func bodyWeight() throws {
        let gain = WeightGoal(.gain, startLb: 180, advanced: false, at: now)
        let goal = try #require(shown([own("deadlift", 400), own(nil, 200)], weight: gain, maxes: [:]))
        #expect(goal.source == .weight)
        #expect(goal.targetLb > 180)
        #expect(shown([own(nil, 200)], maxes: [:])?.source == .own)
        #expect(shown([], maxes: [:]) == nil)
    }
}
