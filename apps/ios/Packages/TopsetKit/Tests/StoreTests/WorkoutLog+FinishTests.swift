import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Finishing a workout with the lifter's settings")
struct WorkoutLogFinishTests {
    let container: ModelContainer
    let log: WorkoutLog
    let athlete: Athlete

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        athlete = Profile(context: container.mainContext).create(
            name: "", account: .init(email: nil, appleUserID: nil), goal: .muscle, experience: .intermediate)
    }

    private func finishBench(at loadLb: Double) throws -> WorkoutResult.NextTime? {
        try finishBenchWorkout(at: loadLb).nextTimes.first
    }

    private func finishBenchWorkout(at loadLb: Double) throws -> WorkoutResult {
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let workout = log.start()
        let entry = log.add(bench, to: workout, for: athlete)
        for set in entry.orderedSets {
            log.update(set, loadLb: loadLb, reps: 12)
            log.log(set, via: .row, restSeconds: 0)
        }
        return try #require(log.finish(workout))
    }

    @Test("fixed progression keeps the weight")
    func fixed() throws {
        athlete.preferences?.progression = .fixed
        #expect(try finishBench(at: 185)?.loadLb == 185)
    }

    @Test("the barbell step comes from Settings")
    func step() throws {
        athlete.preferences?.stepBarbellLb = 10
        #expect(try finishBench(at: 185)?.loadLb == 195)
    }

    @Test("each lift keeps today's working sets for the summary")
    func sets() throws {
        let next = try #require(try finishBench(at: 185))
        #expect(!next.sets.isEmpty)
        #expect(next.sets.allSatisfy { $0.loadLb == 185 && $0.reps == 12 })
    }

    @Test("a new lift done twice in one workout has one set of figures, from both")
    func sameLiftTwice() throws {
        let workout = log.start()
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        for loadLb in [135.0, 185] {
            for set in log.add(bench, to: workout, for: athlete).orderedSets {
                log.update(set, loadLb: loadLb, reps: 8)
                log.log(set, via: .row, restSeconds: 0)
            }
        }
        let result = try #require(log.finish(workout))
        #expect(result.nextTimes.count == 2)
        let stats = try container.mainContext.fetch(FetchDescriptor<ExerciseStats>())
        #expect(stats.count == 1)
        #expect(stats.first?.lastSets.allSatisfy { $0.loadLb == 185 } == true)
    }

    @Test("a lift with no set logged is counted as skipped")
    func skipped() throws {
        let workout = log.start()
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: athlete)
        _ = log.add(try #require(Catalog.exercise("back-squat")), to: workout, for: athlete)
        for set in bench.orderedSets {
            log.update(set, loadLb: 185, reps: 8)
            log.log(set, via: .row, restSeconds: 0)
        }
        let result = try #require(log.finish(workout))
        #expect(result.skippedLifts == 1)
        #expect(result.nextTimes.map(\.exerciseID) == ["barbell-bench-press"])
        #expect(try finishBenchWorkout(at: 185).skippedLifts == 0)
    }

    @Test("a new best carries the estimate it beat")
    func previousBest() throws {
        let first = try finishBenchWorkout(at: 185)
        #expect(first.bests.isEmpty)
        let second = try finishBenchWorkout(at: 205)
        let best = try #require(second.bests.first)
        #expect(best.previousLb != nil)
        #expect(best.best.e1rmLb > best.previousLb ?? .infinity)
    }
}
