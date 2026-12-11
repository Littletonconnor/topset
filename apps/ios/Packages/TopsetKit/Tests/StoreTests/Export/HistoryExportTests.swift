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
}
