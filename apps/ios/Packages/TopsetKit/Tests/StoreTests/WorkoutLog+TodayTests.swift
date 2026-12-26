import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Workout log: today's reading")
struct WorkoutLogTodayTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Three earlier sessions of each lift, every set `load × reps @ 8`, so Topset knows them.
    private func history(_ lifts: [(id: String, loadLb: Double, reps: Int)]) throws {
        for weeksAgo in [3, 2, 1] {
            let date = Date.now.addingTimeInterval(-Double(weeksAgo) * 7 * 86_400)
            let workout = log.start(at: date)
            for lift in lifts {
                let entry = log.add(try #require(Catalog.exercise(lift.id)), to: workout, for: nil)
                while entry.orderedSets.count < 3 { log.addSet(to: entry) }
                for set in entry.orderedSets {
                    log.update(set, loadLb: lift.loadLb, reps: lift.reps)
                    log.log(set, via: .row, restSeconds: 0, at: date)
                    log.rate(set, rpe: 8)
                }
            }
            _ = log.finish(workout, at: date)
        }
    }

    /// Logs a lift's first working set today and rates it.
    private func logFirst(_ entry: WorkoutExercise, loadLb: Double, reps: Int, rpe: Double) throws -> WorkoutSet {
        let first = try #require(entry.orderedSets.first { $0.type == .working })
        log.update(first, loadLb: loadLb, reps: reps)
        log.log(first, via: .row, restSeconds: 0)
        log.rate(first, rpe: rpe)
        return first
    }

    @Test("two light first lifts start a later lift of the same muscles lighter, and Undo puts it back")
    func lightDay() throws {
        try history([("back-squat", 225, 8), ("leg-press", 300, 10), ("leg-extension", 100, 10)])
        let workout = log.start()
        let squat = log.add(try #require(Catalog.exercise("back-squat")), to: workout, for: nil)
        let press = log.add(try #require(Catalog.exercise("leg-press")), to: workout, for: nil)
        let extensions = log.add(try #require(Catalog.exercise("leg-extension")), to: workout, for: nil)
        let planned = try #require(extensions.targetLoadLb)
        #expect(log.todayLoads(after: try logFirst(squat, loadLb: 225, reps: 5, rpe: 10)) == nil)
        let change = try #require(log.todayLoads(after: try logFirst(press, loadLb: 300, reps: 6, rpe: 10)))
        #expect(change.because.hasPrefix("Your first lifts were down today"))
        let working = extensions.orderedSets.filter { $0.type != .warmup }
        #expect(working.allSatisfy { ($0.loadLb ?? 0) < planned })
        log.undo(change)
        #expect(working.allSatisfy { $0.loadLb == planned })
    }

    @Test("lifts that read as expected change nothing")
    func usualDay() throws {
        try history([("back-squat", 225, 8), ("leg-press", 300, 10), ("leg-extension", 100, 10)])
        let workout = log.start()
        let squat = log.add(try #require(Catalog.exercise("back-squat")), to: workout, for: nil)
        let press = log.add(try #require(Catalog.exercise("leg-press")), to: workout, for: nil)
        _ = log.add(try #require(Catalog.exercise("leg-extension")), to: workout, for: nil)
        _ = log.todayLoads(after: try logFirst(squat, loadLb: 225, reps: 8, rpe: 8))
        #expect(log.todayLoads(after: try logFirst(press, loadLb: 300, reps: 10, rpe: 8)) == nil)
    }

    @Test("a top set lifted lighter than planned sets the back-offs from what was lifted")
    func backOffs() throws {
        let workout = log.start()
        let squat = log.add(try #require(Catalog.exercise("back-squat")), to: workout, for: nil)
        while squat.orderedSets.count < 3 { log.addSet(to: squat) }
        squat.backoffPct = 10
        squat.repsMin = 3
        squat.repsMax = 5
        squat.rpeMin = 7
        squat.rpeMax = 8
        for set in squat.orderedSets { log.update(set, loadLb: 200, reps: 5) }
        let change = try #require(log.todayLoads(after: try logFirst(squat, loadLb: 180, reps: 5, rpe: 8)))
        // 10% under the 180 lifted, rounded to the gym: well under the 180 planned back-offs would have used.
        #expect(change.loadLb > 150 && change.loadLb < 170)
        let backOffs = squat.orderedSets.filter { $0.type != .warmup && !$0.isLogged }
        #expect(!backOffs.isEmpty)
        #expect(backOffs.allSatisfy { $0.loadLb == change.loadLb })
    }
}
