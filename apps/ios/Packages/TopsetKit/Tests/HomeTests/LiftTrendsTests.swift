import Activities
import Foundation
import Store
import SwiftData
import Testing

@testable import Home

@MainActor
@Suite("Lift trends")
struct LiftTrendsTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A finished workout with `sets` logged sets of each lift at `load` × 5.
    private func workout(_ lifts: [String], sets: Int, load: Double, daysAgo: Double) throws -> Workout {
        let start = Date.now.addingTimeInterval(-daysAgo * 86_400)
        let workout = log.start(at: start)
        for id in lifts {
            let entry = log.add(try #require(Catalog.exercise(id)), to: workout, for: nil)
            for set in entry.orderedSets.prefix(sets) {
                log.update(set, loadLb: load, reps: 5)
                log.log(set, via: .row, restSeconds: 0, at: start.addingTimeInterval(60))
            }
        }
        _ = log.finish(workout, at: start.addingTimeInterval(3600))
        return workout
    }

    @Test("the most-trained lift of the last 90 days comes first, with its history")
    func ranksByRecentSets() throws {
        let workouts = [
            try workout(["barbell-bench-press"], sets: 3, load: 185, daysAgo: 120),
            try workout(["barbell-bench-press"], sets: 3, load: 185, daysAgo: 100),
            try workout(["back-squat", "barbell-bench-press"], sets: 3, load: 225, daysAgo: 10),
            try workout(["back-squat"], sets: 3, load: 235, daysAgo: 3),
        ]
        let lifts = LiftTrends.lifts(from: workouts, now: .now)
        #expect(lifts.map(\.id) == ["back-squat", "barbell-bench-press"])
        let squat = try #require(lifts.first)
        #expect(squat.history.count == 2)
        #expect(squat.e1rmLb == squat.history.last)
        #expect((squat.changeLb ?? 0) > 0)
        #expect(lifts.last?.history.count == 3)
    }

    @Test("short names drop the second word unless the first says too little")
    func shortNames() {
        #expect(LiftTrends.shortName("Bench Press") == "Bench")
        #expect(LiftTrends.shortName("Romanian Deadlift") == "Romanian Deadlift")
        #expect(LiftTrends.shortName("Deadlift") == "Deadlift")
    }
}
