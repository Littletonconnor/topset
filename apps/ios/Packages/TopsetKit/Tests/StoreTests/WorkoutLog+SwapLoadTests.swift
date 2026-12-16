import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: a swap's first load")
struct WorkoutLogSwapLoadTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("a dumbbell bench the lifter has never done starts near their incline bench, not at the floor")
    func related() throws {
        let incline = try #require(Catalog.exercise("incline-barbell-bench-press"))
        for weeksAgo in [3, 2, 1] {
            let date = Date.now.addingTimeInterval(-Double(weeksAgo) * 7 * 86_400)
            let workout = log.start(at: date)
            let entry = log.add(incline, to: workout, for: nil)
            while entry.orderedSets.count < 3 { log.addSet(to: entry) }
            for set in entry.orderedSets {
                log.update(set, loadLb: 155, reps: 8)
                log.log(set, via: .row, restSeconds: 0, at: date)
                log.rate(set, rpe: 8)
            }
            _ = log.finish(workout, at: date)
        }
        let today = log.add(incline, to: log.start(), for: nil)
        let dumbbell = try #require(Catalog.exercise("dumbbell-bench-press"))
        let added = try #require(log.swap(today, for: dumbbell, athlete: nil))
        let load = try #require(added.targetLoadLb)
        // Incline e1RM about 200; dumbbell bench is 0.38 / 0.85 of it, about 89 per hand at 1RM.
        #expect(load > 40 && load < 90)
        #expect(added.targetReason?.hasPrefix("Starting near your") == true)
    }
}
