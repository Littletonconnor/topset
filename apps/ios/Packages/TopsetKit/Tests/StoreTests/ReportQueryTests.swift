import Foundation
import HistoryFiles
import Store
import SwiftData
import Testing

@MainActor
@Suite("Report queries")
struct ReportQueryTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// A finished workout with one logged bench set, at noon on a local date.
    private func finished(on localDate: String) throws {
        let day = try #require(ProgramBook.date(from: localDate, calendar: .iso))
        let start = day.addingTimeInterval(12 * 3600)
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        let workout = log.start(name: "Bench", at: start)
        let entry = log.add(bench, to: workout, for: nil)
        let set = try #require(entry.orderedSets.first)
        log.update(set, loadLb: 135, reps: 8)
        log.log(set, via: .row, restSeconds: 0, at: start)
        _ = log.finish(workout, at: start.addingTimeInterval(60))
    }

    @Test("a report reads its own week and the one before, nothing else")
    func onePeriod() throws {
        for date in ["2026-11-23", "2026-11-30", "2026-12-01", "2026-12-08", "2026-12-09", "2026-12-10"] {
            try finished(on: date)
        }
        let now = try #require(ProgramBook.date(from: "2026-12-20", calendar: .iso))
        let weeks = ReportQuery.weeks(in: container.mainContext, from: "2026-12-07", to: "2026-12-13", now: now)
        #expect(weeks.map(\.id) == ["2026-12-07", "2026-11-30"])
        #expect(weeks.map(\.workouts) == [3, 2])
    }

    @Test("opening a report stays inside its budget with years of history")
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
        let limit = try Self.budget("open_report")
        // One untimed read first: the process's first SwiftData fetch is a launch cost, which the cold-launch
        // budget covers, and on CI's shared simulator it alone took 8.5 to 23 ms.
        _ = ReportQuery.weeks(in: container.mainContext, from: "2026-12-07", to: "2026-12-13", now: now)
        let clock = ContinuousClock()
        let times = (0..<20).map { _ in
            clock.measure {
                _ = ReportQuery.weeks(in: container.mainContext, from: "2026-12-07", to: "2026-12-13", now: now)
            }
        }
        // The fastest: the code's own cost is the floor, and the shared runner pausing the test or running
        // other tests beside it only adds to a run. A slower read slows every run, the fastest too.
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "open_report took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/ReportQueryTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
