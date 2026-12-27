import Foundation
import SwiftData
import Testing
import Training

@testable import Store

/// A lift's best over its whole history, read off the main thread, and the
/// main actor's part of rebuilding its figures staying small however long
/// that history is.
@MainActor
@Suite("Exercise bests")
struct ExerciseBestsTests {
    let container: ModelContainer
    let start = Date(timeIntervalSince1970: 1_765_000_000)

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    /// Finished squat workouts every other day, newest last, each 3 × 5 at `load(index)`.
    private func seed(_ indices: Range<Int>, load: (Int) -> Double) throws {
        let context = container.mainContext
        let squat = try #require(Catalog.exercise("back-squat"))
        for index in indices {
            let date = start.addingTimeInterval(Double(index) * 2 * 86_400)
            let workout = Workout(name: "Lower", startedAt: date)
            workout.status = .completed
            workout.endedAt = date.addingTimeInterval(3_600)
            context.insert(workout)
            let entry = WorkoutExercise(
                exercise: squat, position: 1,
                plan: PrescriptionInput(sets: 3, reps: Bounds(min: 5, max: 5), rpe: nil, target: .rpe),
                targetLoadLb: nil, lastTime: nil)
            entry.workout = workout
            context.insert(entry)
            for position in 1...3 {
                let set = WorkoutSet(
                    position: position, row: Prefill.Row(type: .working, loadLb: load(index), reps: 5))
                set.rpe = 8
                set.completedAt = date.addingTimeInterval(Double(position) * 180)
                set.exercise = entry
                context.insert(set)
            }
        }
        try context.save()
    }

    @Test("the best is the heaviest session anywhere in the history, with its set and day")
    func findsBest() throws {
        try seed(0..<10) { $0 == 3 ? 275 : 225 }
        let bests = ExerciseBests.find(for: ["back-squat", "plank"], in: container.mainContext)
        let best = try #require(bests["back-squat"])
        #expect(best.set.loadLb == 275)
        #expect(best.at == start.addingTimeInterval(3 * 2 * 86_400))
        #expect(bests["plank"] == nil)
    }

    @Test("rebuilding a lift keeps its best, and takes no longer with ten times the history")
    func rebuildIsSmall() throws {
        let load: (Int) -> Double = { $0 == 40 ? 315 : 225 + Double($0 % 5) * 5 }
        let log = WorkoutLog(context: container.mainContext)
        try seed(0..<20, load: load)
        let short = try fastestRebuild(log)
        try seed(20..<200, load: load)
        let fastest = try fastestRebuild(log)
        let stats = try #require(ExerciseStatsQuery.stats(for: "back-squat", in: container.mainContext))
        #expect(stats.bestSet?.hasPrefix("315") == true)
        // The main actor's share reads the latest few workouts only, so 200 cost what 20 do.
        // The budget's reason is in perf-budgets.json.
        let limit = try Self.budget("rebuild_stats")
        #expect(fastest < .milliseconds(limit), "rebuild_stats took \(fastest), budget \(limit) ms")
        #expect(fastest < short * 2 + .milliseconds(2), "200 workouts took \(fastest), 20 took \(short)")
    }

    /// The fastest of ten rebuilds after one untimed one: the shared runner pausing
    /// the test or running other tests beside it only adds to a run.
    private func fastestRebuild(_ log: WorkoutLog) throws -> Duration {
        let bests = ExerciseBests.find(for: ["back-squat"], in: container.mainContext)
        log.rebuildStats(for: ["back-squat"], bests: bests)
        let stats = try #require(ExerciseStatsQuery.stats(for: "back-squat", in: container.mainContext))
        #expect(stats.bestE1RMLb == bests["back-squat"]?.e1rmLb)
        try container.mainContext.save()
        let clock = ContinuousClock()
        let times = (0..<10).map { _ in clock.measure { log.rebuildStats(for: ["back-squat"], bests: bests) } }
        return try #require(times.min())
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/ExerciseBestsTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
