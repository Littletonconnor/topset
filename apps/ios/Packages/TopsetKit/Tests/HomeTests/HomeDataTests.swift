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

    @Test("two workouts on one day are one day lifted, and both count as workouts logged here")
    func daysLifted() async throws {
        try workout(["barbell-bench-press"], load: 185, daysAgo: 0)
        try workout(["back-squat"], load: 225, daysAgo: 0)
        try workout(["back-squat"], load: 225, daysAgo: 1)
        let data = await HomeData.load(from: container, now: now)
        #expect(data.liftedOn.count == 2)
        #expect(data.cardioOnly.isEmpty)
        #expect(data.workouts == 3)
        #expect(data.loggedHere == 3)
    }

    @Test("an empty log has no days and no program")
    func emptyLog() async {
        let data = await HomeData.load(from: container, now: now)
        #expect(data == HomeData(now: now))
    }

    @Test("Today's week is ready within its budget with a year of training")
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
