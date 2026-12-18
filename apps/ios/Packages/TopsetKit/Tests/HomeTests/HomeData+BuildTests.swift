import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Home

/// Home's sets per muscle: which sets count and which muscles show.
@MainActor
@Suite("Home sets per muscle")
struct HomeDataBuildTests {
    let container: ModelContainer
    let log: WorkoutLog
    let now = Date.now

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A finished workout with three logged sets of each lift at `load` × 5, rated `rpe` when given.
    private func workout(_ lifts: [String], load: Double, daysAgo: Double, rpe: Double? = nil) throws {
        let start = now.addingTimeInterval(-daysAgo * 86_400 - 3600)
        let workout = log.start(at: start)
        for id in lifts {
            let entry = log.add(try #require(Catalog.exercise(id)), to: workout, for: nil)
            for set in entry.orderedSets.prefix(3) {
                log.update(set, loadLb: load, reps: 5)
                if let rpe { log.rate(set, rpe: rpe) }
                log.log(set, via: .row, restSeconds: 0, at: start.addingTimeInterval(60))
            }
        }
        _ = log.finish(workout, at: start.addingTimeInterval(1800))
    }

    @Test("sets per muscle count only hard sets: a set at RPE 6 is not one")
    func easySetsDontCount() async throws {
        try workout(["barbell-bench-press"], load: 135, daysAgo: 0, rpe: 6)
        try workout(["back-squat"], load: 225, daysAgo: 0, rpe: 8)
        let data = await HomeData.load(from: container, now: now)
        let sets = Dictionary(uniqueKeysWithValues: data.volume.map { ($0.group, $0.sets) })
        #expect(sets["Chest"] == nil)
        #expect(sets["Quads"] == 3)
    }

    @Test("a muscle trained in the last four weeks but not this week shows at 0, past four weeks it drops out")
    func skippedMuscleShows() async throws {
        try workout(["back-squat"], load: 225, daysAgo: 14)
        try workout(["barbell-bench-press"], load: 185, daysAgo: 0)
        let data = await HomeData.load(from: container, now: now)
        let sets = Dictionary(uniqueKeysWithValues: data.volume.map { ($0.group, $0.sets) })
        #expect(sets["Chest"] == 3)
        #expect(sets["Quads"] == 0)
        // Glutes have no floor of their own, so they never read as behind.
        #expect(sets["Glutes"] == nil)
        #expect(data.volume.last?.sets == 0)
    }

    @Test("a muscle last trained five weeks ago drops out")
    func oldMuscleDropsOut() async throws {
        try workout(["back-squat"], load: 225, daysAgo: 35)
        try workout(["barbell-bench-press"], load: 185, daysAgo: 0)
        let data = await HomeData.load(from: container, now: now)
        #expect(!data.volume.contains { $0.group == "Quads" })
    }
}
