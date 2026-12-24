import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Editing a finished workout")
struct WorkoutLogEditTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A finished bench workout at one weight, three sets of 5.
    private func bench(_ loadLb: Double) throws -> Workout {
        let lift = try #require(Catalog.exercise("barbell-bench-press"))
        let workout = log.start()
        let entry = log.add(lift, to: workout, for: nil)
        for set in entry.orderedSets.filter({ $0.type.isWork }) {
            log.update(set, loadLb: loadLb, reps: 5)
            log.log(set, via: .row, restSeconds: 0)
        }
        #expect(log.finish(workout) != nil)
        return workout
    }

    private func best() -> Double? {
        ExerciseStatsQuery.stats(for: "barbell-bench-press", in: container.mainContext)?.bestE1RMLb
    }

    @Test("a mistyped weight leaves the best and the next weight once it is fixed")
    func fixesTypo() async throws {
        let workout = try bench(315)
        let wrong = try #require(best())
        let edits = WorkoutLog.edits(of: workout)
        #expect(!WorkoutLog.isChanged(edits))
        for set in edits[0].sets { set.loadLb = 135 }
        #expect(WorkoutLog.isChanged(edits))
        #expect(workout.orderedExercises[0].orderedSets.allSatisfy { $0.type == .warmup || $0.loadLb == 315 })
        await log.refigure(log.save(edits, to: workout))
        #expect(workout.orderedExercises[0].orderedSets.allSatisfy { $0.type == .warmup || $0.loadLb == 135 })
        let fixed = try #require(best())
        #expect(fixed < wrong)
    }

    @Test("sets can be added and removed, and the last one stays")
    func addsAndRemoves() throws {
        let workout = try bench(135)
        var edits = WorkoutLog.edits(of: workout)
        let count = edits[0].sets.count
        edits[0].addSet()
        #expect(log.save(edits, to: workout) == ["barbell-bench-press"])
        #expect(workout.orderedExercises[0].orderedSets.count == count + 1)
        let everyLogged = workout.orderedExercises[0].orderedSets.allSatisfy(\.isLogged)
        #expect(everyLogged)
        edits = WorkoutLog.edits(of: workout)
        edits[0].sets.removeAll()
        #expect(log.save(edits, to: workout).isEmpty)
        #expect(workout.orderedExercises[0].orderedSets.count == count + 1)
    }

    @Test("deleting a workout takes its bests with it")
    func deletes() async throws {
        _ = try bench(135)
        let lifts = log.delete(try bench(225))
        await log.refigure(lifts)
        let left = try #require(best())
        #expect(left < 200)
    }
}
