import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Home

@MainActor
@Suite("Home data")
struct HomeDataTests {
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

    /// A finished workout with three logged sets of each lift at `load` × 5.
    private func workout(_ lifts: [String], load: Double, daysAgo: Double) throws {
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

    @Test("hard sets count per muscle group, in full for the main muscle and half for the helpers")
    func hardSets() async throws {
        try workout(["barbell-bench-press"], load: 185, daysAgo: 0)
        let data = await HomeData.load(from: container, now: now)
        let sets = Dictionary(uniqueKeysWithValues: data.volume.map { ($0.group, $0.sets) })
        #expect(sets["Chest"] == 3)
        #expect(sets["Arms"] == 1.5)
        #expect(sets["Shoulders"] == 1.5)
        #expect(data.volume.first?.group == "Chest")
        // Each group aims for the floor of the band the lifter's AI reads.
        #expect(data.volume.first { $0.group == "Chest" }?.target == 10)
        #expect(data.volume.first { $0.group == "Shoulders" }?.target == 16)
        #expect(data.sessionsThisWeek == 1)
    }

    @Test("Consistency counts days trained this month, two workouts on one day once")
    func monthsCountDays() async throws {
        try workout(["barbell-bench-press"], load: 185, daysAgo: 0)
        try workout(["back-squat"], load: 225, daysAgo: 0)
        let data = await HomeData.load(from: container, now: now)
        #expect(data.months.count == 3)
        // Both started an hour ago, so on the same day, whichever month that is.
        #expect(data.months.map(\.trained).reduce(0, +) == 1)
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
        #expect(bench.trend == bench.points)
        #expect(bench.trendChangeLb == bench.e1rmLb - first)
        #expect(data.liftRanking.first == "barbell-bench-press")
        #expect(data.workouts == 2)
    }

    @Test("a new best says how much it beat the last one by, and since when")
    func recordGain() async throws {
        try workout(["barbell-bench-press"], load: 185, daysAgo: 20)
        try workout(["barbell-bench-press"], load: 185, daysAgo: 15)
        try workout(["barbell-bench-press"], load: 195, daysAgo: 1)
        let record = try #require(await HomeData.load(from: container, now: now).latestRecord)
        #expect(record.gain?.pounds == 10)
        // The last day at the weight it beat, not the first.
        #expect(record.gain?.since == now.addingTimeInterval(-15 * 86_400 - 3600))
    }

    @Test("lifts rank by how many workouts trained them, the most first")
    func ranking() async throws {
        try workout(["back-squat", "barbell-bench-press"], load: 185, daysAgo: 20)
        try workout(["barbell-bench-press"], load: 195, daysAgo: 10)
        let data = await HomeData.load(from: container, now: now)
        #expect(data.liftRanking == ["barbell-bench-press", "back-squat"])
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

    @Test("Wilks is worked out with the data, on both scales, from squat, bench press and deadlift")
    func wilks() async throws {
        try workout(["back-squat", "barbell-bench-press", "deadlift", "front-squat"], load: 225, daysAgo: 1)
        BodyLog(context: container.mainContext).record(.bodyweightLb, value: 180, at: now, now: now)
        let data = await HomeData.load(from: container, now: now)
        #expect(data.wilksMissing == nil)
        #expect(data.wilks[.men]?.parts.map(\.id) == ["back-squat", "barbell-bench-press", "deadlift"])
        #expect((data.wilks[.women]?.score ?? 0) > (data.wilks[.men]?.score ?? 0))
    }

    @Test("Home's widget data is ready within its budget with a year of training")
    func budget() async throws {
        for day in stride(from: 1, to: 365, by: 2) {
            try workout(
                ["back-squat", "barbell-bench-press", "deadlift"], load: 135 + Double(day / 10), daysAgo: Double(day))
        }
        // A weigh-in every other day, so Wilks works out its whole line in the build.
        for day in stride(from: 0, to: 90, by: 2) {
            BodyLog(context: container.mainContext).record(
                .bodyweightLb, value: 180 + Double(day % 5), at: now.addingTimeInterval(-Double(day) * 86_400), now: now
            )
        }
        let limit = try Self.budget("home_data")
        let clock = ContinuousClock()
        var times: [Duration] = []
        for _ in 0..<5 {
            let start = clock.now
            _ = await HomeData.load(from: container, now: now)
            times.append(clock.now - start)
        }
        // The fastest: the shared runner pausing the test or running other tests beside it only adds to a run.
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "home_data took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    static func budget(_ id: String, file: String = #filePath) throws -> Int {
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
