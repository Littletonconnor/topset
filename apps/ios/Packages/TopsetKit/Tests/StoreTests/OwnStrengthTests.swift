import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("The lifter's own strength")
struct OwnStrengthTests {
    let container: ModelContainer
    let now = Date(timeIntervalSince1970: 1_798_000_000)

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    /// A finished workout of one lift: three sets of five, rated or not.
    @discardableResult
    private func train(
        _ id: String = "barbell-bench-press", daysAgo: Int, load: Double, rpe: Double? = 8
    ) throws -> Workout {
        let context = container.mainContext
        let date = now.addingTimeInterval(-Double(daysAgo) * 86_400)
        let workout = Workout(name: "Upper", startedAt: date)
        workout.status = .completed
        workout.endedAt = date.addingTimeInterval(3_600)
        context.insert(workout)
        let entry = WorkoutExercise(
            exercise: try #require(Catalog.exercise(id)), position: 1,
            plan: PrescriptionInput(sets: 3, reps: Bounds(min: 5, max: 5), rpe: nil, target: .rpe),
            targetLoadLb: nil, lastTime: nil)
        entry.workout = workout
        context.insert(entry)
        for position in 1...3 {
            let set = WorkoutSet(position: position, row: Prefill.Row(type: .working, loadLb: load, reps: 5))
            set.rpe = rpe
            set.completedAt = date.addingTimeInterval(Double(position) * 180)
            set.exercise = entry
            context.insert(set)
        }
        let stats = ExerciseStatsQuery.stats(for: id, in: context)
        if let stats {
            stats.lastPerformedAt = max(stats.lastPerformedAt, date)
        } else {
            context.insert(ExerciseStats(exerciseID: id, name: Catalog.name(id), performedAt: date))
        }
        try context.save()
        return workout
    }

    private func read(_ id: String = "barbell-bench-press") -> OwnStrength.Lift? {
        OwnStrength.read(id, in: container.mainContext, now: now).lift
    }

    @Test("the level's set, what it was before today, and the gain come from this phone's workouts")
    func figures() throws {
        try train(daysAgo: 90, load: 180)
        try train(daysAgo: 10, load: 190)
        try train(daysAgo: 0, load: 200)
        let lift = try #require(read())
        #expect(lift.levelSet?.loadLb == 200)
        #expect(lift.before?.loadLb == 190)
        #expect(lift.best?.loadLb == 200)
        #expect(try #require(lift.gain) > 10)
        #expect(lift.ask == nil)
    }

    @Test("another lift's workouts aren't counted, and one never logged has nothing")
    func one() throws {
        try train(daysAgo: 9, load: 180)
        try train("back-squat", daysAgo: 2, load: 250)
        #expect(read()?.levelSet?.loadLb == 180)
        #expect(read("back-squat")?.levelSet?.loadLb == 250)
        #expect(read("deadlift") == nil)
    }

    @Test("a set with no RPE asks for one, and the answer gives the level")
    func rating() async throws {
        try train(daysAgo: 1, load: 185, rpe: nil)
        let ask = try #require(read()?.ask)
        #expect(ask.loadLb == 185 && ask.reps == 5)
        let lift = WorkoutLog(context: container.mainContext).rate(setID: ask.setID, rpe: 9)
        #expect(lift == "barbell-bench-press")
        let after = try #require(await OwnStrength.load("barbell-bench-press", from: container, now: now).lift)
        #expect(after.levelSet?.loadLb == 185 && after.ask == nil)
        #expect(WorkoutLog(context: container.mainContext).rate(setID: "set_gone", rpe: 9) == nil)
    }

    @Test("a set from over a week ago isn't asked about, and an easy one doesn't earn a level")
    func quiet() throws {
        try train(daysAgo: 8, load: 185, rpe: nil)
        try train("back-squat", daysAgo: 1, load: 250, rpe: 6)
        for id in ["barbell-bench-press", "back-squat"] {
            let lift = try #require(read(id))
            #expect(lift.ask == nil && lift.levelSet == nil)
        }
    }
}
