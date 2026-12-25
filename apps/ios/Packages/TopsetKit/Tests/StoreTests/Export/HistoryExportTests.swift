import Foundation
import HistoryFiles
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

    @Test("CSV in kilograms names the unit and reads back to the same pounds")
    func csvInKilograms() throws {
        let csv = HistoryExport(context: container.mainContext).csv(unit: .kilograms)
        let lines = csv.split(separator: "\n")
        #expect(lines[0].contains("load_kg"))
        #expect(lines[1].contains(",82.78,8,8"))
        let again = try HistoryFile.read(csv)
        let load = try #require(again.workouts.first?.exercises.first?.sets.first?.loadLb)
        #expect(abs(load - 182.5) < 0.1)
    }

    @Test("JSON carries the athlete and every session in the API's shapes")
    func json() throws {
        let data = try HistoryExport(context: container.mainContext).json()
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object["format"] as? String == "topset-export")
        #expect((object["sessions"] as? [Any])?.count == 1)
        #expect((object["athlete"] as? [String: Any])?["display_name"] as? String == "Connor")
    }

    @Test("A range keeps only its workouts")
    func range() throws {
        let context = container.mainContext
        let march = ExportRange.months.interval(from: date("2024-03-15"), through: date("2024-03-15"))
        let april = ExportRange.months.interval(from: date("2024-04-15"), through: date("2024-04-15"))
        let inside = HistoryExport(context: context, range: march)
        #expect(inside.csv().split(separator: "\n").count == 2)
        let outside = HistoryExport(context: context, range: april)
        #expect(outside.csv().split(separator: "\n").count == 1)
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

    private func date(_ text: String) -> Date {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        let components = DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12)
        return Calendar.current.date(from: components) ?? .distantPast
    }

    @Test("CSV gives lifts done in turn the same superset letter, and it reads back in")
    func supersets() throws {
        let context = container.mainContext
        let text = """
            started_at,ended_at,workout,exercise_id,exercise,set,type,load_lb,reps,rpe,superset
            2026-12-01T17:00:00Z,,Upper,pull-up,Pull-Up,1,working,,8,8,A
            2026-12-01T17:00:00Z,,Upper,chest-dip,Dip,1,working,,10,8,A
            """
        HistoryImporter(context: context).apply(try HistoryFile.read(text), fileName: "topset.csv")
        let csv = HistoryExport(context: context).csv()
        let lines = csv.split(separator: "\n")
        #expect(lines[0].hasSuffix(",rpe,superset"))
        #expect(lines.filter { $0.hasSuffix(",A") }.count == 2)
        let again = try HistoryFile.read(csv)
        #expect(again.workouts.last?.exercises.map(\.superset) == ["A", "A"])
    }
}
