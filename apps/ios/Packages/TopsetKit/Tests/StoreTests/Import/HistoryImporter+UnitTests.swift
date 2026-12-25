import Foundation
import HistoryFiles
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("The unit of an import")
struct HistoryImporterUnitTests {
    let container: ModelContainer
    let importer: HistoryImporter
    let defaults: UserDefaults

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        defaults = try #require(UserDefaults(suiteName: "import-tests-\(UUID().uuidString)"))
        importer = HistoryImporter(context: container.mainContext, defaults: defaults)
        _ = Profile(context: container.mainContext).create(
            name: "", account: .init(email: nil, appleUserID: nil), goal: .strength, experience: .intermediate)
    }

    private static func strong(_ load: String) -> String {
        """
        Date,Workout Name,Exercise Name,Set Order,Weight,Reps
        2024-04-02 07:00:00,Push,Bench Press (Barbell),1,\(load),8
        """
    }

    @Test("a file with no unit reads as kilograms when its loads are about 1/2.2 of the phone's")
    func fromHistory() throws {
        let log = try HistoryFile.read(HistoryImporterTests.text, unit: .pounds)
        try #require(importer.apply(log, fileName: "strong.csv") != nil)
        let taken = importer.snapshot()
        let metric = try HistoryFile.read(Self.strong("85"))
        #expect(metric.needsUnit)
        #expect(HistoryImporter.unitFromHistory(metric, snapshot: taken) == .kilograms)
        #expect(HistoryImporter.unitFromHistory(try HistoryFile.read(Self.strong("190")), snapshot: taken) == .pounds)
    }

    @Test("with nothing else to go by, a file is in the lifter's own unit; one that names its unit keeps it")
    func preferred() throws {
        let taken = importer.snapshot()
        func load(_ text: String, _ unit: WeightUnit) throws -> Double? {
            let data = Data(text.utf8)
            let file = HistoryImporter.settled(try HistoryFile.read(data), from: data, preferred: unit, snapshot: taken)
            return file.workouts.first?.exercises.first?.sets.first?.loadLb
        }
        #expect(try load(Self.strong("100"), .pounds) == 100)
        #expect(try load(Self.strong("100"), .kilograms) == WeightUnit.kilograms.toPounds(100))
        #expect(try load("Date,Exercise,Weight (lbs),Reps\n2024-04-02,Squat,100,5", .kilograms) == 100)
    }
}
