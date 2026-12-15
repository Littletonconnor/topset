import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Exercise stats query")
struct ExerciseStatsQueryTests {
    let container: ModelContainer

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    private func insert(_ id: String, next: Double?) {
        let stats = ExerciseStats(exerciseID: id, name: id, performedAt: .now)
        stats.nextLoadLb = next
        container.mainContext.insert(stats)
    }

    @Test("next loads come from your own history, only for the exercises asked for")
    func nextLoads() {
        insert("back-squat", next: 245)
        insert("barbell-bench-press", next: 195)
        insert("plank", next: nil)
        let loads = ExerciseStatsQuery.nextLoads(
            for: ["back-squat", "plank", "barbell-row"], in: container.mainContext)
        #expect(loads == ["back-squat": 245])
    }

    @Test("bests are read once for the workout's lifts, and lifts with none are left out")
    func bestE1RMs() {
        insert("back-squat", next: 245)
        insert("plank", next: nil)
        let squat = ExerciseStats(exerciseID: "barbell-bench-press", name: "bench", performedAt: .now)
        squat.bestE1RMLb = 240
        container.mainContext.insert(squat)
        let bests = ExerciseStatsQuery.bestE1RMs(
            for: ["barbell-bench-press", "plank", "barbell-row"], in: container.mainContext)
        #expect(bests == ["barbell-bench-press": 240])
    }

    @Test("a whole program's next loads take well under a frame")
    func nextLoadsAreFast() throws {
        for index in 0..<300 { insert("exercise-\(index)", next: Double(100 + index)) }
        // Saved, as the app's stats are: unsaved, every fetch also checks each of them in memory.
        try container.mainContext.save()
        let program = Set((0..<30).map { "exercise-\($0 * 7)" })
        _ = ExerciseStatsQuery.nextLoads(for: program, in: container.mainContext)
        let clock = ContinuousClock()
        let times = (0..<20).map { _ in
            clock.measure { _ = ExerciseStatsQuery.nextLoads(for: program, in: container.mainContext) }
        }
        // The main-thread budget per change is 8 ms; this keeps a wide margin. The fastest run, after one
        // untimed: the shared runner pausing the test or running other tests beside it only adds to a run.
        #expect(try #require(times.min()) < .milliseconds(4))
    }

    @Test("an exercise's history reads newest first while a new workout is still unsaved")
    func exposuresWithUnsavedWorkout() throws {
        let context = container.mainContext
        let log = WorkoutLog(context: context)
        let squat = try #require(Catalog.exercise("back-squat"))
        let day: TimeInterval = 86_400
        let dates = (1...3).map { Date.now.addingTimeInterval(-Double($0) * day) }
        for date in dates {
            let workout = log.start(at: date)
            let logged = log.add(squat, to: workout, for: nil)
            for set in logged.orderedSets {
                log.update(set, loadLb: 225, reps: 5)
                log.log(set, via: .row, restSeconds: 0, at: date)
            }
            _ = log.finish(workout, at: date)
        }
        // Starting a program day fills warm-ups, which read this history,
        // before the new workout is saved.
        let today = Workout(name: "Today")
        context.insert(today)
        let entry = WorkoutExercise(
            exercise: squat, position: 1, plan: PrescriptionInput(sets: 3, reps: nil, rpe: nil, target: .rpe),
            targetLoadLb: nil, lastTime: nil)
        entry.workout = today
        context.insert(entry)
        #expect(context.hasChanges)

        let history = ExerciseStatsQuery.exposures(of: "back-squat", before: .now, in: context, limit: 2)
        #expect(history.compactMap(\.workout?.startedAt) == Array(dates.prefix(2)))
    }
}
