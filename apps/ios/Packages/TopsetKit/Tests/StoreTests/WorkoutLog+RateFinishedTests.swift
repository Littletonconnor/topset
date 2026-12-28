import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Rating a finished workout's sets")
struct WorkoutLogRateFinishedTests {
    let container: ModelContainer
    let log: WorkoutLog
    let athlete: Athlete
    let bench = "barbell-bench-press"

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        athlete = Profile(context: container.mainContext).create(
            name: "", account: .init(email: nil, appleUserID: nil), goal: .muscle, experience: .intermediate)
    }

    /// Three bench sets that add weight unless one was too hard, and a row.
    private func finish(at loadLb: Double, reps: Int = 8, daysAgo: Double = 0, rpe: Double? = nil) throws -> (
        Workout, WorkoutResult
    ) {
        let started = Date.now.addingTimeInterval(-daysAgo * 86_400 - 3_600)
        let workout = log.start(at: started)
        for id in [bench, "barbell-row"] {
            let entry = log.add(try #require(Catalog.exercise(id)), to: workout, for: athlete)
            entry.repsMin = 6
            entry.repsMax = 8
            entry.rpeMin = 8
            entry.rpeMax = 8
            entry.targetLoadLb = loadLb
            for set in entry.orderedSets {
                log.update(set, loadLb: loadLb, reps: reps)
                if let rpe { log.rate(set, rpe: rpe) }
                log.log(set, via: .row, restSeconds: 0, at: started.addingTimeInterval(600))
            }
        }
        return (workout, try #require(log.finish(workout, at: started.addingTimeInterval(1_800))))
    }

    private func benchSet(_ workout: Workout) throws -> WorkoutSet {
        try #require(workout.orderedExercises.first?.orderedSets.last { $0.type.isWork })
    }

    private var stats: ExerciseStats? { ExerciseStatsQuery.stats(for: bench, in: container.mainContext) }

    /// Four sessions with a hard set are what makes a lifter's ratings count toward the weight.
    @Test("an all-out set keeps the weight, and taking it back adds it again")
    func allOut() async throws {
        for week in 1...5 { _ = try finish(at: 180, daysAgo: Double(7 * week), rpe: 9) }
        let (workout, result) = try finish(at: 185)
        let added = try #require(result.nextTimes.first?.loadLb)
        #expect(added > 185)

        log.rate(try benchSet(workout), rpe: 10)
        let rated = await log.refigure(result, of: workout, for: [bench])
        #expect(rated.nextTimes.first?.loadLb == 185, "\(rated.nextTimes.first?.because ?? "")")
        #expect(stats?.nextLoadLb == 185)

        log.rate(try benchSet(workout), rpe: nil)
        let back = await log.refigure(rated, of: workout, for: [bench])
        #expect(back == result)
        #expect(stats?.nextLoadLb == added)
    }

    @Test("last time and the best it beat stay the ones from before the workout")
    func before() async throws {
        _ = try finish(at: 180, daysAgo: 7)
        let (workout, result) = try finish(at: 185)
        let best = try #require(result.best(for: bench))
        log.rate(try benchSet(workout), rpe: 8)
        let once = await log.refigure(result, of: workout, for: [bench])
        let twice = await log.refigure(once, of: workout, for: [bench])
        #expect(once == twice)
        #expect(twice.nextTimes.first?.lastTime.allSatisfy { $0.loadLb == 180 } == true)
        #expect(twice.best(for: bench)?.previousLb == best.previousLb)
        #expect(twice.bests.map(\.exerciseID) == result.bests.map(\.exerciseID))
        #expect(stats?.lastSets.allSatisfy { $0.loadLb == 185 } == true)
        #expect(stats?.bestE1RMLb == twice.best(for: bench)?.best.e1rmLb)
    }

    @Test("a lift's first workout is still no new best once it is rated")
    func firstTime() async throws {
        let (workout, result) = try finish(at: 185)
        #expect(result.bests.isEmpty)
        log.rate(try benchSet(workout), rpe: 7)
        #expect(await log.refigure(result, of: workout, for: [bench]).bests.isEmpty)
    }

    @Test("a lift that wasn't rated keeps what it had")
    func others() async throws {
        let (workout, result) = try finish(at: 185)
        log.rate(try benchSet(workout), rpe: 10)
        let rated = await log.refigure(result, of: workout, for: [bench])
        #expect(rated.nextTimes.last == result.nextTimes.last)
    }
}
