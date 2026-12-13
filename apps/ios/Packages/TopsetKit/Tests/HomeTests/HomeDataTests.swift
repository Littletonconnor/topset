import Contracts
import Foundation
import Store
import SwiftData
import Testing

@testable import Home

@MainActor
@Suite("Home data")
struct HomeDataTests {
    let container: ModelContainer
    let log: WorkoutLog
    let now = Date.now

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A finished workout with three logged sets of each lift at `load` × 5.
    fileprivate func workout(_ lifts: [String], load: Double, daysAgo: Double) throws {
        let start = now.addingTimeInterval(-daysAgo * 86_400 - 3600)
        let workout = log.start(at: start)
        for id in lifts {
            let entry = log.add(try #require(Catalog.exercise(id)), to: workout, for: nil)
            for set in entry.orderedSets.prefix(3) {
                log.update(set, loadLb: load, reps: 5)
                log.log(set, via: .row, restSeconds: 0, at: start.addingTimeInterval(60))
            }
        }
        _ = log.finish(workout, at: start.addingTimeInterval(1800))
    }

    @Test("hard sets count in full for the main muscle and half for the helpers")
    func hardSets() async throws {
        try workout(["barbell-bench-press"], load: 185, daysAgo: 0)
        let data = await HomeData.load(from: container, now: now)
        let sets = Dictionary(uniqueKeysWithValues: data.volume.map { ($0.group, $0.sets) })
        #expect(sets["Chest"] == 3)
        #expect(sets["Triceps"] == 1.5)
        #expect(sets["Front Delts"] == 1.5)
        #expect(data.volume.first?.group == "Chest")
        #expect(data.sessionsThisWeek == 1)
    }

    @Test("week labels are formatted once per load, this week first")
    func weekRanges() async {
        let data = await HomeData.load(from: container, now: now)
        #expect(data.weekRanges.count == 12)
        #expect(data.weekRanges.first == DayRange.week(containing: now))
        #expect(data.weekRanges.allSatisfy { $0.contains("–") })
    }

    @Test("a week label names one month, or both when the week crosses into the next")
    func weekRangeAcrossMonths() throws {
        let mid = try #require(Calendar.iso.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 12)))
        let across = try #require(Calendar.iso.date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 12)))
        #expect(DayRange.week(containing: mid) == "Dec 7–13")
        #expect(DayRange.week(containing: across) == "Nov 30–Dec 6")
    }

    @Test("Strength shows each lift's estimated max and its change over the window")
    func strengthChange() async throws {
        try workout(["barbell-bench-press"], load: 185, daysAgo: 20)
        try workout(["barbell-bench-press"], load: 205, daysAgo: 10)
        let data = await HomeData.load(from: container, now: now)
        let bench = try #require(data.lifts["barbell-bench-press"])
        #expect(bench.points.count == 2)
        let first = try #require(bench.points.first)
        #expect(bench.e1rmLb > first)
        #expect(bench.changeLb == bench.e1rmLb - first)
        #expect(data.mainLift == "barbell-bench-press")
        #expect(data.workouts == 2)
    }

    @Test("a bodyweight goal with no weigh-ins has no current value and is not reached")
    func bodyweightGoalWithoutWeighIns() async throws {
        let board = HomeBoard(context: container.mainContext)
        _ = board.addGoal(.init(kind: "bodyweight", exerciseID: nil, loadLb: 185), at: now)
        let data = await HomeData.load(from: container, now: now)
        let goal = try #require(data.goals.first)
        #expect(goal.currentLb == nil)
        #expect(goal.targetLb == 185)
        #expect(!goal.reached)
        #expect(data.weighIns.isEmpty)
    }

    @Test("an empty log gives every widget its empty state")
    func emptyLog() async {
        let data = await HomeData.load(from: container, now: now)
        #expect(data.lifts.isEmpty)
        #expect(data.volume.isEmpty)
        #expect(data.latestRecord == nil)
        #expect(data.workouts == 0)
    }

    @Test("Home's widget data is ready within its budget with a year of training")
    func budget() async throws {
        for day in stride(from: 1, to: 365, by: 2) {
            try workout(
                ["back-squat", "barbell-bench-press", "deadlift"], load: 135 + Double(day / 10), daysAgo: Double(day))
        }
        let limit = try Self.budget("home_data")
        let clock = ContinuousClock()
        var times: [Duration] = []
        for _ in 0..<5 {
            let start = clock.now
            _ = await HomeData.load(from: container, now: now)
            times.append(clock.now - start)
        }
        let median = times.sorted()[2]
        #expect(median < .milliseconds(limit), "home_data took \(median), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/HomeTests/HomeDataTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}

extension HomeDataTests {
    @Test("probe: where home_data spends its time")
    func probe() async throws {
        for day in stride(from: 1, to: 365, by: 2) {
            try workout(
                ["back-squat", "barbell-bench-press", "deadlift"], load: 135 + Double(day / 10), daysAgo: Double(day))
        }
        _ = await HomeData.load(from: container, now: now)
        let report = await Self.stages(container, now: now)
        Issue.record("PROBE \(report)")
    }

    @concurrent
    nonisolated private static func stages(_ container: ModelContainer, now: Date) async -> String {
        let clock = ContinuousClock()
        var marks: [(String, Duration)] = []
        var last = clock.now
        func mark(_ name: String) {
            let time = clock.now
            marks.append((name, time - last))
            last = time
        }
        let context = ModelContext(container)
        mark("context")
        let window = DateInterval(start: now.addingTimeInterval(-84 * 86_400), end: now.addingTimeInterval(86_400))
        var recent = WorkoutQuery.completed(in: window)
        recent.relationshipKeyPathsForPrefetching = [\.exercises]
        let workouts = (try? context.fetch(recent)) ?? []
        mark("workouts \(workouts.count)")
        let fetched = (try? context.fetch(WorkoutQuery.sets(in: window))) ?? []
        mark("sets \(fetched.count)")
        let logged = HomeData.logged(fetched)
        mark("group \(logged.count)")
        _ = try? context.fetchCount(WorkoutQuery.completed())
        mark("count")
        var oldest = WorkoutQuery.completed()
        oldest.sortBy = [SortDescriptor(\.startedAt)]
        oldest.fetchLimit = 1
        _ = try? context.fetch(oldest)
        mark("oldest")
        let stats = (try? context.fetch(FetchDescriptor<ExerciseStats>())) ?? []
        mark("stats \(stats.count)")
        _ = try? context.fetch(ProgramQuery.all())
        mark("programs")
        _ = try? context.fetch(HomeData.healthDays(endingOn: now))
        mark("health")
        _ = try? context.fetch(FetchDescriptor<LifterGoal>())
        mark("goals")
        var walked = 0
        for workout in workouts { walked += workout.exercises.count }
        mark("walk exercises \(walked)")
        _ = HomeData.lifts(workouts, sets: logged)
        mark("lifts")
        _ = HomeData.mainLift(workouts)
        mark("mainLift")
        _ = HomeData.volume(workouts, sets: logged)
        mark("volume")
        _ = (0..<12).map { back in
            DayRange.week(containing: Calendar.iso.date(byAdding: .weekOfYear, value: -back, to: now) ?? now)
        }
        mark("weekRanges")
        _ = HomeData.latestRecord(stats)
        mark("latestRecord")
        return withExtendedLifetime(fetched) {
            marks.map { name, time in
                let micros =
                    Int(time.components.attoseconds / 1_000_000_000_000) + Int(time.components.seconds) * 1_000_000
                return "\(name)=\(micros)us"
            }
            .joined(separator: " ")
        }
    }
}
