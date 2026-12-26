import Contracts
import Foundation
import HistoryFiles
import Store
import SwiftData
import Testing

@MainActor
@Suite("The week a finished workout fills")
struct FinishWeekTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A finished workout with one logged bench set, at noon on a local date.
    private func finished(on localDate: String, loadLb: Double = 135, lift: String = "barbell-bench-press") throws {
        let day = try #require(ProgramBook.date(from: localDate, calendar: .iso))
        let start = day.addingTimeInterval(12 * 3600)
        let bench = try #require(Catalog.exercise(lift))
        let workout = log.start(name: "Bench", at: start)
        let entry = log.add(bench, to: workout, for: nil)
        let set = try #require(entry.orderedSets.first)
        log.update(set, loadLb: loadLb, reps: 8)
        log.log(set, via: .row, restSeconds: 0, at: start)
        _ = log.finish(workout, at: start.addingTimeInterval(60))
    }

    @Test("days lifted count once each, and the planned days ahead skip today and days already lifted")
    func counts() {
        let start = Date(timeIntervalSince1970: 1_797_206_400)
        let days = (0..<7).map { index in
            FinishWeek.Day(
                date: start.addingTimeInterval(Double(index) * 86_400), letter: "M", isToday: index == 3,
                lifted: [0, 1, 3].contains(index), planned: [0, 1, 3, 4, 6].contains(index))
        }
        let week = FinishWeek(days: days, planned: 5, deload: false, lifetime: 12)
        #expect(week.lifted == 3)
        #expect(week.plannedAhead.map(\.date) == [days[4].date, days[6].date])
    }

    @Test("reads this week's days lifted and every workout ever finished")
    func reads() throws {
        for date in ["2026-12-07", "2026-12-14", "2026-12-16", "2026-12-16"] {
            try finished(on: date)
        }
        let now = try #require(ProgramBook.date(from: "2026-12-16", calendar: .iso)).addingTimeInterval(13 * 3600)
        let week = FinishWeek.read(container.mainContext, now: now)
        #expect(week.lifted == 2)
        #expect(week.lifetime == 4)
        #expect(week.planned == nil)
        #expect(week.plates.map(\.name) == ["Bench", "Bench"])
        #expect(week.plates.map(\.isToday) == [false, true])
        #expect(!week.isShared)
    }

    @Test("a run puts no plate on the bar and counts toward no planned day")
    func runs() throws {
        try finished(on: "2026-12-14")
        let run = try #require(ProgramBook.date(from: "2026-12-15", calendar: .iso)).addingTimeInterval(7 * 3600)
        log.logRun(RunEntry(exerciseID: "outdoor-run", startedAt: run, metres: 6437, seconds: 2400))
        let week = FinishWeek.read(container.mainContext, now: run.addingTimeInterval(3600))
        #expect(week.lifted == 1)
        #expect(week.plates.map(\.name) == ["Bench"])
        #expect(week.lifetime == 2)
    }

    @Test("a plate is gold when a lift done before beats its best, never on a first time")
    func goldPlates() throws {
        for (date, load) in [("2026-12-07", 135.0), ("2026-12-14", 135), ("2026-12-16", 155)] {
            try finished(on: date, loadLb: load)
        }
        try finished(on: "2026-12-17", lift: "back-squat")
        let now = try #require(ProgramBook.date(from: "2026-12-17", calendar: .iso)).addingTimeInterval(13 * 3600)
        let week = FinishWeek.read(container.mainContext, now: now)
        #expect(week.plates.map(\.newBest) == [false, true, false])
    }

    @Test("reading the week stays inside its budget with years of history")
    func budget() throws {
        let calendar = Calendar.iso
        let first = try #require(ProgramBook.date(from: "2024-01-01", calendar: calendar))
        // Brought in as one file: logging them one tap at a time took ten seconds and more.
        var lines = ["Date,Workout Name,Exercise Name,Weight (lbs),Reps"]
        for day in stride(from: 0, to: 3 * 365, by: 3) {
            let date = try #require(calendar.date(byAdding: .day, value: day, to: first))
            let name = LocalDate.string(for: date, calendar: calendar)
            lines.append("\(name) 12:00:00,Bench,Bench Press (Barbell),135,8")
        }
        let file = try HistoryFile.read(lines.joined(separator: "\n"))
        HistoryImporter(context: container.mainContext).apply(file, fileName: "history.csv")
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Workout>()) == 365)
        let now = try #require(ProgramBook.date(from: "2026-12-20", calendar: calendar))
        let limit = try Self.budget("finish_week")
        // One untimed read first: the process's first SwiftData fetch is a launch cost.
        _ = FinishWeek.read(container.mainContext, now: now)
        let clock = ContinuousClock()
        let times = (0..<20).map { _ in clock.measure { _ = FinishWeek.read(container.mainContext, now: now) } }
        // The fastest: the shared runner pausing the test only adds to a run; a slower read slows them all.
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "finish_week took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/FinishWeekTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}

extension FinishWeekTests {
    @Test("the program's next workout comes with its day, past the one just done")
    func nextWorkout() throws {
        let monday = try #require(ProgramBook.date(from: "2026-12-14", calendar: .iso))
        let now = monday.addingTimeInterval(2 * 86_400 + 18 * 3600)
        #expect(FinishWeek.read(container.mainContext, now: now).next == nil)
        ProgramBook(context: container.mainContext).start(ProgramBookTests.plan, startOn: monday)
        let next = try #require(FinishWeek.read(container.mainContext, now: now).next)
        #expect(next.name == "Push A")
        #expect(next.date.map { LocalDate.string(for: $0) } == "2026-12-23")
    }
}
