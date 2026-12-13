import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Exporting history")
struct HistoryExportTests {
    let container: ModelContainer

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        _ = Profile(context: container.mainContext).create(
            name: "Connor", account: .init(email: nil, appleUserID: nil), goal: .strength, experience: .intermediate)
        let text = """
            Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,Notes,Workout Notes,RPE
            2024-03-02 07:41:12,"Push, heavy",1h,Bench Press (Barbell),1,182.5,8,0,0,,,8
            """
        let file = try HistoryFile.read(text, unit: .pounds)
        HistoryImporter(context: container.mainContext).apply(file, fileName: "strong.csv")
    }

    @Test("CSV has one row per set, quotes names with commas, and reads back in")
    func csv() throws {
        let csv = HistoryExport(context: container.mainContext).csv()
        let lines = csv.split(separator: "\n")
        #expect(lines.count == 2)
        #expect(lines[1].contains("\"Push, heavy\",barbell-bench-press,Barbell Bench Press,1,working,182.5,8,8"))
        let again = try HistoryFile.read(csv)
        #expect(again.workouts.first?.exercises.first?.exerciseID == "barbell-bench-press")
        #expect(again.workouts.first?.name == "Push, heavy")
    }

    @Test("JSON carries the athlete and every session in the API's shapes")
    func json() throws {
        let data = try HistoryExport(context: container.mainContext).json()
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object["format"] as? String == "topset-export")
        #expect((object["sessions"] as? [Any])?.count == 1)
        #expect((object["athlete"] as? [String: Any])?["display_name"] as? String == "Connor")
    }

    @Test("A range keeps only its workouts and counts them")
    func range() throws {
        let context = container.mainContext
        let march = ExportRange.months.interval(from: date("2024-03-15"), through: date("2024-03-15"))
        let april = ExportRange.months.interval(from: date("2024-04-15"), through: date("2024-04-15"))
        let inside = HistoryExport(context: context, range: march)
        #expect(inside.csv().split(separator: "\n").count == 2)
        #expect(inside.summary().workouts == 1)
        #expect(inside.summary().sets == 1)
        let outside = HistoryExport(context: context, range: april)
        #expect(outside.csv().split(separator: "\n").count == 1)
        #expect(outside.summary() == .init(workouts: 0, sets: 0, first: nil, last: nil))
        #expect(outside.lastWorkout() != nil)
        let json = try #require(try JSONSerialization.jsonObject(with: outside.json()) as? [String: Any])
        #expect((json["sessions"] as? [Any])?.isEmpty == true)
        #expect(json["athlete"] != nil)
    }

    @Test("File names name the month or months a range covers")
    func fileNames() {
        let one = ExportRange.months.interval(from: date("2026-12-02"), through: date("2026-12-02"))
        let several = ExportRange.months.interval(from: date("2026-09-02"), through: date("2026-12-02"))
        #expect(HistoryExport.fileName("csv", range: one) == "topset-2026-12.csv")
        #expect(HistoryExport.fileName("json", range: several) == "topset-2026-09-to-2026-12.json")
        #expect(HistoryExport.fileName("csv", at: date("2026-12-11")) == "topset-2026-12-11.csv")
    }

    @Test("Counting two years of training for the range menu stays fast")
    func summaryIsFast() throws {
        let lifts = ["Bench Press (Barbell)", "Squat (Barbell)", "Deadlift (Barbell)", "Overhead Press (Barbell)"]
        var lines = ["Date,Workout Name,Exercise Name,Set Order,Weight (lbs),Reps"]
        for day in 0..<300 {
            let date = String(format: "2025-%02d-%02d 07:00:00", 1 + day / 28, 1 + day % 28)
            for lift in lifts {
                for set in 1...5 { lines.append("\(date),Day \(day),\(lift),\(set),\(135 + day % 50),5") }
            }
        }
        let file = try HistoryFile.read(lines.joined(separator: "\n"))
        HistoryImporter(context: container.mainContext).apply(file, fileName: "two-years.csv")
        let export = HistoryExport(context: container.mainContext)
        let summary = export.summary()
        #expect(summary.workouts == 301)
        let elapsed = ContinuousClock().measure { _ = export.summary() }
        // Runs once per range change, after the frame; a few frames at most.
        #expect(elapsed < .milliseconds(50), "summary took \(elapsed)")
    }

    private func date(_ text: String) -> Date {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        let components = DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12)
        return Calendar.current.date(from: components) ?? .distantPast
    }
}
