import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: do this again")
struct WorkoutLogAgainTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A finished workout: bench with `benchSets` working sets logged, then a row with none.
    private func past(benchSets: Int) throws -> Workout {
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let row = try #require(Catalog.exercise("barbell-row"))
        let workout = log.start(name: "Upper", at: Date(timeIntervalSince1970: 1_790_000_000))
        let first = log.add(bench, to: workout, for: nil)
        log.add(row, to: workout, for: nil)
        while first.sets.count(where: { $0.type != .warmup }) < benchSets { log.addSet(to: first) }
        for set in first.orderedSets.filter({ $0.type != .warmup }).prefix(benchSets) {
            log.update(set, loadLb: 185, reps: 8)
            log.log(set, via: .row, restSeconds: 0)
        }
        _ = log.finish(workout, at: Date(timeIntervalSince1970: 1_790_003_600))
        return workout
    }

    @Test("starts the same lifts with the same number of sets, under the old name")
    func sameLifts() throws {
        let old = try past(benchSets: 4)
        let again = try #require(log.again(old, for: nil))
        #expect(again.id != old.id)
        #expect(again.name == "Upper")
        #expect(again.orderedExercises.map(\.exerciseID) == ["barbell-bench-press"])
        let bench = try #require(again.orderedExercises.first)
        #expect(bench.plannedSets == 4)
        #expect(bench.sets.allSatisfy { !$0.isLogged })
    }

    @Test("in the program's deload week it opens lighter, as Today's workout does")
    func deloadWeek() throws {
        let old = try past(benchSets: 4)
        let usual = try #require(log.again(old, for: nil))
        let load = try #require(usual.orderedExercises.first?.targetLoadLb)
        log.discard(usual)
        let day = ProgramDay(
            dayKey: "upper", name: "Upper", weekday: .mon,
            prescriptions: [
                Prescription(
                    slotKey: "bench.1", exerciseID: "barbell-bench-press", sets: 4, reps: WireRange(min: 6, max: 8),
                    target: .rpe)
            ])
        ProgramBook(context: container.mainContext).start(
            ProgramSpec(name: "Block", goal: "muscle", weeks: 4, deload: PlanDeload(weeks: [1]), days: [day]),
            startOn: .now)
        let lighter = try #require(log.again(old, for: nil))
        #expect(lighter.deload)
        let bench = try #require(lighter.orderedExercises.first)
        #expect(bench.plannedSets == 3)
        #expect(bench.sets.count { $0.type.isWork } == 3)
        let lighterLoad = try #require(bench.targetLoadLb)
        #expect(lighterLoad < load)
        #expect(bench.targetReason?.hasPrefix("Deload week") == true)
    }

    @Test("nothing starts while another workout is running")
    func oneAtATime() throws {
        let old = try past(benchSets: 2)
        _ = log.start(name: "Legs")
        #expect(log.again(old, for: nil) == nil)
    }
}
