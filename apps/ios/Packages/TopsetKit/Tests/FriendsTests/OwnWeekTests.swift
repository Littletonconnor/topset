import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Friends
@testable import Store

@MainActor
@Suite("The lifter's own week")
struct OwnWeekTests {
    private let container: ModelContainer
    private let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Thursday noon, so the days before it are in the same week.
    private var now: Date { WeekDays(containing: .now).interval.start.addingTimeInterval(3.5 * 86_400) }

    private func walk(daysAgo: Double, metres: Double) {
        log.logRun(
            RunEntry(
                exerciseID: RunExercises.walk, startedAt: now.addingTimeInterval(-daysAgo * 86_400),
                metres: metres, seconds: metres))
    }

    /// Brings in one lifting day through the importer, as a file would.
    private func lift(daysAgo: Double, sets: Int = 1) throws {
        let day = LocalDate.string(for: now.addingTimeInterval(-daysAgo * 86_400))
        let rows = (0..<sets).map { "\(day) 07:00:00,Upper,Bench Press (Barbell),\(135 + $0),8" }
        let text = (["Date,Workout Name,Exercise Name,Weight (lbs),Reps"] + rows).joined(separator: "\n")
        HistoryImporter(context: container.mainContext).apply(try HistoryFile.read(text), fileName: "\(day).csv")
    }

    @Test("counts lifting days on the bar and walks on the trail, since Monday only")
    func week() throws {
        try lift(daysAgo: 1)
        try lift(daysAgo: 8)
        walk(daysAgo: 2, metres: 3000)
        walk(daysAgo: 9, metres: 5000)
        let week = OwnWeek.read(in: container.mainContext, now: now)
        #expect(week.days == [LocalDate.string(for: now.addingTimeInterval(-86_400))])
        #expect(week.metres == 3000)
        #expect(week.sets == 1 && week.newestSets == 1)
    }

    @Test("counts the week's working sets, and the newest workout's among them")
    func sets() throws {
        try lift(daysAgo: 2, sets: 5)
        try lift(daysAgo: 1, sets: 3)
        try lift(daysAgo: 8, sets: 4)
        let week = OwnWeek.read(in: container.mainContext, now: now)
        #expect(week.sets == 8 && week.newestSets == 3)
    }

    @Test("a full week reads inside its budget with 80 workouts on the phone")
    func budget() throws {
        for week in 0..<20 { for day in 0..<4 { try lift(daysAgo: Double(week * 7 + day), sets: 15) } }
        for day in 0..<4 { walk(daysAgo: Double(day), metres: 3000) }
        let limit = try Self.budget("own_week")
        _ = OwnWeek.read(in: container.mainContext, now: now)
        let clock = ContinuousClock()
        let times = (0..<20).map { _ in clock.measure { _ = OwnWeek.read(in: container.mainContext, now: now) } }
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "own_week took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/FriendsTests/OwnWeekTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
