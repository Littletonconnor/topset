import Foundation
import Store
import SwiftData
import Testing

@MainActor
@Suite("Workout log and Apple Health")
struct WorkoutLogHealthTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private func finished(at date: Date) throws -> Workout {
        let workout = log.start(at: date)
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let set = try #require(entry.orderedSets.first)
        log.update(set, loadLb: 185, reps: 8)
        log.log(set, via: .row, restSeconds: 0, at: date.addingTimeInterval(60))
        _ = log.finish(workout, at: date.addingTimeInterval(1800))
        return workout
    }

    @Test("finished workouts wait for Health until they are written once")
    func writesEachWorkoutOnce() throws {
        let now = Date.now
        let old = try finished(at: now.addingTimeInterval(-10 * 86_400))
        let recent = try finished(at: now.addingTimeInterval(-3600))
        #expect(log.workoutsAwaitingHealth(since: now.addingTimeInterval(-7 * 86_400)).map(\.id) == [recent.id])
        let id = UUID()
        log.recordHealthWorkout(recent, id: id)
        log.recordHealthWorkout(recent, id: UUID())
        #expect(recent.healthWorkoutID == id.uuidString)
        #expect(log.workoutsAwaitingHealth(since: .distantPast).map(\.id) == [old.id])
    }

    @Test("a running workout is never written")
    func skipsRunningWorkouts() {
        _ = log.start()
        #expect(log.workoutsAwaitingHealth(since: .distantPast).isEmpty)
    }
}
