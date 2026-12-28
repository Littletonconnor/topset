import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("A weight that looks mistyped")
struct WorkoutLogLoadInDoubtTests {
    let container: ModelContainer
    let log: WorkoutLog
    let bench: CatalogExercise

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        bench = try #require(Catalog.exercise("barbell-bench-press"))
        _ = try finish([185, 185, 185], daysAgo: 3)
    }

    /// Logs a bench workout at these weights, eight reps each, and leaves it running.
    private func train(_ loads: [Double], daysAgo: Double = 0) -> (workout: Workout, sets: [WorkoutSet]) {
        let workout = log.start(at: Date.now.addingTimeInterval(-daysAgo * 86_400))
        let entry = log.add(bench, to: workout, for: nil)
        for (set, load) in zip(entry.orderedSets, loads) {
            log.update(set, loadLb: load, reps: 8)
            log.log(set, via: .row, restSeconds: 0)
            log.rate(set, rpe: 8)
        }
        return (workout, entry.orderedSets)
    }

    private func finish(_ loads: [Double], daysAgo: Double = 0) throws -> WorkoutResult {
        try #require(log.finish(train(loads, daysAgo: daysAgo).workout))
    }

    private func stats() throws -> ExerciseStats {
        try #require(ExerciseStatsQuery.stats(for: bench.id, in: container.mainContext))
    }

    @Test("is logged, asked about, and never a best or next time's weight")
    func countsForNothing() throws {
        let best = try stats().bestE1RMLb
        let (workout, sets) = train([185, 1850, 185])
        #expect(sets.map(\.loadInDoubt) == [false, true, false])
        #expect(sets.allSatisfy { $0.isLogged } && sets[1].loadLb == 1850)
        let result = try #require(log.finish(workout))
        #expect(result.bests.isEmpty)
        #expect(try stats().bestE1RMLb == best)
        #expect(try #require(stats().nextLoadLb) < 200)
    }

    @Test("fixed, it counts like any other set")
    func fixed() throws {
        let (_, sets) = train([185, 1850])
        log.update(sets[1], loadLb: 185, reps: 8)
        #expect(!sets[1].loadInDoubt)
        #expect(sets.counted[1].loadLb == 185)
    }

    @Test("confirmed, it counts, and saving it again never asks twice")
    func confirmed() throws {
        let (workout, sets) = train([185, 1850])
        log.confirmLoad(of: sets[1])
        #expect(!sets[1].loadInDoubt)
        #expect(sets.counted[1].loadLb == 1850)
        #expect(try #require(log.finish(workout)).bests.count == 1)
    }

    @Test("never goes to the sets after it")
    func carriesNowhere() throws {
        let workout = log.start()
        let sets = log.add(bench, to: workout, for: nil).orderedSets
        let planned = sets[1].loadLb
        log.update(sets[0], loadLb: 1850, reps: 8)
        log.carry(1850, from: planned, after: sets[0])
        #expect(sets[1].loadLb == planned)
    }

    @Test("a first weight on a new lift, and a real jump, ask nothing")
    func realWeights() throws {
        #expect(train([205, 225]).sets.allSatisfy { !$0.loadInDoubt })
    }

    @Test("taken back or undone, the question goes and comes back with the set")
    func undone() throws {
        let (_, sets) = train([1850])
        let deleted = try #require(log.delete(sets[0]))
        log.restore(deleted)
        let back = try #require(sets.first?.exercise ?? log.activeWorkout()?.orderedExercises.first)
        #expect(back.orderedSets.contains { $0.loadInDoubt })
        let set = try #require(back.orderedSets.first { $0.loadInDoubt })
        log.unlog(set)
        #expect(!set.loadInDoubt)
    }

    @Test("a finished workout edited to a wild weight asks too")
    func edited() throws {
        let (workout, _) = train([185, 185])
        _ = log.finish(workout)
        let edits = WorkoutLog.edits(of: workout)
        edits[0].sets[0].loadLb = 1850
        #expect(log.save(edits, to: workout) == [bench.id])
        #expect(workout.orderedExercises[0].orderedSets[0].loadInDoubt)
    }
}
