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
    private func workout(_ lifts: [String], sets: Int, load: Double, daysAgo: Double) throws {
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
    }

    @Test("the most-trained lift of the last 90 days comes first, with its history")
    func ranksByRecentSets() async throws {
        try workout(["barbell-bench-press"], sets: 3, load: 185, daysAgo: 120)
        try workout(["barbell-bench-press"], sets: 3, load: 185, daysAgo: 100)
        try workout(["back-squat", "barbell-bench-press"], sets: 3, load: 225, daysAgo: 10)
        try workout(["back-squat"], sets: 3, load: 235, daysAgo: 3)
        let lifts = await LiftTrends.load(from: container, now: .now)
        #expect(lifts.map(\.id) == ["back-squat", "barbell-bench-press"])
        let squat = try #require(lifts.first)
        #expect(squat.history.count == 2)
        #expect(squat.e1rmLb == squat.history.last)
        #expect((squat.changeLb ?? 0) > 0)
        #expect(lifts.last?.history.count == 3)
    }

    @Test("six months of lifts are ready within their budget with a year of training")
    func budget() async throws {
        for day in stride(from: 1, to: 365, by: 2) {
            try workout(
                ["back-squat", "barbell-bench-press", "deadlift"], sets: 3, load: 135 + Double(day / 10),
                daysAgo: Double(day))
        }
        let limit = try HomeDataTests.budget("widget_lifts")
        let clock = ContinuousClock()
        var times: [Duration] = []
        for _ in 0..<5 {
            let start = clock.now
            _ = await LiftTrends.load(from: container, now: .now)
            times.append(clock.now - start)
        }
        // The fastest: the shared runner pausing the test or running other tests beside it only adds to a run.
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "widget_lifts took \(fastest), budget \(limit) ms")
    }

    @Test("short names drop the second word unless the first says too little")
    func shortNames() {
        #expect(LiftTrends.shortName("Bench Press") == "Bench")
        #expect(LiftTrends.shortName("Romanian Deadlift") == "Romanian Deadlift")
        #expect(LiftTrends.shortName("Deadlift") == "Deadlift")
    }
}
