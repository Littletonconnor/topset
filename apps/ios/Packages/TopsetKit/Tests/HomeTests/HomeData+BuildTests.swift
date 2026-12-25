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
    /// Last week's Wednesday at noon: workouts an hour or days before it stay
    /// in their week whenever the tests run, Monday just after midnight included.
    let now: Date = {
        let calendar = Calendar.iso
        let week = calendar.dateInterval(of: .weekOfYear, for: .now)?.start ?? .now
        return calendar.date(byAdding: .hour, value: -7 * 24 + 2 * 24 + 12, to: week) ?? .now
    }()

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

    @Test("until the week's first workout the card counts last week, and says so")
    func lastWeekUntilTheFirstWorkout() async throws {
        try workout(["barbell-bench-press"], load: 185, daysAgo: 7)
        let before = await HomeData.load(from: container, now: now)
        #expect(before.volumeIsLastWeek)
        #expect(before.volume.first { $0.group == "Chest" }?.sets == 3)

        try workout(["back-squat"], load: 225, daysAgo: 0)
        let after = await HomeData.load(from: container, now: now)
        #expect(!after.volumeIsLastWeek)
        #expect(after.volume.first { $0.group == "Chest" }?.sets == 0)
    }

    @Test("of two bests from one workout, the heavier lift is the one shown, whatever order they come in")
    func recordTie() {
        let day = now
        func stats(_ id: String, _ name: String, best: Double, at: Date) -> ExerciseStats {
            let stats = ExerciseStats(exerciseID: id, name: name, performedAt: at)
            (stats.bestE1RMLb, stats.bestAt) = (best, at)
            return stats
        }
        let curl = stats("dumbbell-curl", "Dumbbell Curl", best: 50, at: day)
        let squat = stats("back-squat", "Back Squat", best: 315, at: day)
        let old = stats("deadlift", "Deadlift", best: 405, at: day.addingTimeInterval(-86_400))
        #expect(HomeData.latestRecord([curl, squat, old])?.exerciseID == "back-squat")
        #expect(HomeData.latestRecord([old, squat, curl])?.exerciseID == "back-squat")
    }

    @Test("a muscle last trained five weeks ago drops out")
    func oldMuscleDropsOut() async throws {
        try workout(["back-squat"], load: 225, daysAgo: 35)
        try workout(["barbell-bench-press"], load: 185, daysAgo: 0)
        let data = await HomeData.load(from: container, now: now)
        #expect(!data.volume.contains { $0.group == "Quads" })
    }
}
