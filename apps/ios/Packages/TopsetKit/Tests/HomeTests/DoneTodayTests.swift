import Foundation
import Store
import SwiftData
import SwiftUI
import Testing
import Training

@testable import Home

@MainActor
@Suite("Done today")
struct DoneTodayTests {
    let container: ModelContainer
    let log: WorkoutLog
    /// Midday today, so a workout an hour earlier is today whenever the tests run.
    let now: Date = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: .now) ?? .now

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A finished workout of three logged sets of bench press, `minutes` long.
    private func workout(hoursAgo: Double, minutes: Double) throws -> Workout {
        let start = now.addingTimeInterval(-hoursAgo * 3600)
        let workout = log.start(at: start)
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        for set in entry.orderedSets.prefix(3) {
            log.update(set, loadLb: 185, reps: 5)
            log.log(set, via: .row, restSeconds: 0, at: start.addingTimeInterval(60))
        }
        _ = log.finish(workout, at: start.addingTimeInterval(minutes * 60))
        return workout
    }

    private func stats(_ id: String, name: String, bestAt: Date?) -> ExerciseStats {
        let stats = ExerciseStats(exerciseID: id, name: name, performedAt: now)
        stats.bestAt = bestAt
        return stats
    }

    @Test("before a workout ends today there is no result, and an earlier day's workout isn't today's")
    func noneYet() throws {
        #expect(DoneToday.from([], stats: [], now: now) == nil)
        let yesterday = try workout(hoursAgo: 30, minutes: 40)
        #expect(DoneToday.from([yesterday], stats: [], now: now) == nil)
    }

    @Test("two workouts today add their time and working sets, and the day opens on today's date")
    func addsUp() throws {
        let first = try workout(hoursAgo: 3, minutes: 40)
        let second = try workout(hoursAgo: 1, minutes: 20)
        let done = try #require(DoneToday.from([second, first], stats: [], now: now))
        #expect(done.key == LocalDate.string(for: now))
        #expect(done.date == first.startedAt)
        #expect(done.durationSeconds == 60 * 60)
        #expect(done.sets == 6)
        #expect(done.bestValue == nil)
    }

    @Test("the newest best set today is named, with a count of any others; older bests don't count")
    func bests() throws {
        let today = try workout(hoursAgo: 1, minutes: 30)
        let stats = [
            stats("barbell-bench-press", name: "Bench press", bestAt: now.addingTimeInterval(-1800)),
            stats("back-squat", name: "Back squat", bestAt: now.addingTimeInterval(-3000)),
            stats("deadlift", name: "Deadlift", bestAt: now.addingTimeInterval(-3 * 86_400)),
        ]
        let done = try #require(DoneToday.from([today], stats: stats, now: now))
        #expect(done.bests == 2)
        #expect(done.bestTitle == "New bests")
        #expect(done.bestValue == "Bench press +1")
        let one = try #require(DoneToday.from([today], stats: Array(stats.prefix(1)), now: now))
        #expect(one.bestTitle == "New best")
        #expect(one.bestValue == "Bench press")
    }
}
