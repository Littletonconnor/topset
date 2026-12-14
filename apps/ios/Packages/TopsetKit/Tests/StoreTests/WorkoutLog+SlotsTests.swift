import Foundation
import Store
import SwiftData
import Testing

@MainActor
@Suite("Judging a program workout's slots")
struct WorkoutLogSlotsTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A slotted lift asked at 6–8 reps @ 7–8, logged at `logged.reps` @ `logged.rpe`.
    private func add(_ id: String, slot: String, to workout: Workout, logged: (reps: Int, rpe: Double)) throws {
        let lift = try #require(Catalog.exercise(id))
        let entry = log.add(lift, to: workout, for: nil)
        entry.slotKey = slot
        entry.repsMin = 6
        entry.repsMax = 8
        entry.rpeMin = 7
        entry.rpeMax = 8
        for set in entry.orderedSets {
            log.update(set, loadLb: 135, reps: logged.reps)
            log.rate(set, rpe: logged.rpe)
            log.log(set, via: .row, restSeconds: 90)
        }
    }

    @Test("finishing keeps the slots that met their target and the ones that missed")
    func finish() throws {
        let workout = log.start(name: "Push A")
        try add("barbell-bench-press", slot: "push-a.1", to: workout, logged: (8, 8))
        try add("incline-dumbbell-bench-press", slot: "push-a.2", to: workout, logged: (5, 9))
        _ = try #require(log.finish(workout))
        #expect(workout.slotsMet == ["push-a.1"])
        #expect(workout.slotsMissed == ["push-a.2"])
    }

    @Test("editing a finished workout's set judges its slots again")
    func editAfterFinish() throws {
        let workout = log.start(name: "Push A")
        try add("barbell-bench-press", slot: "push-a.1", to: workout, logged: (8, 8))
        _ = try #require(log.finish(workout))
        let set = try #require(workout.orderedExercises.first?.orderedSets.last)
        log.update(set, loadLb: 135, reps: 4)
        #expect(workout.slotsMet == [])
        #expect(workout.slotsMissed == ["push-a.1"])
    }
}
