import Foundation
import HistoryFiles
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Names to check")
struct HistoryImporterNamesTests {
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

    private func batch(_ text: String = HistoryImporterTests.text, named file: String = "a.csv") throws -> ImportBatch {
        try #require(importer.apply(try HistoryFile.read(text), fileName: file))
    }

    private func entries(_ id: String) throws -> [WorkoutExercise] {
        try container.mainContext.fetch(FetchDescriptor<WorkoutExercise>()).filter { $0.exerciseID == id }
    }

    @Test("an import lists the names it wasn't sure of, and only those")
    func listed() throws {
        let batch = try batch()
        #expect(batch.names.map(\.name) == ["Hangboard Repeaters"])
        #expect(batch.namesToCheck == 1)
        #expect(batch.names.first?.sets == 1)
        #expect(batch.names.first?.isOwn == true)
        #expect(try container.mainContext.fetch(HistoryImporter.unchecked).map(\.id) == [batch.id])
    }

    @Test("a name moved to another exercise takes its sets along, and the exercise it made goes")
    func moved() throws {
        let batch = try batch()
        let name = try #require(batch.names.first)
        let touched = importer.move(name, in: batch, to: "good-morning")
        #expect(touched == [name.exerciseID, "good-morning"])
        let entry = try #require(try entries("good-morning").first)
        #expect(entry.name == Catalog.exercise("good-morning")?.name)
        #expect(entry.orderedSets.first?.loadLb == 135)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<CustomExercise>()) == 0)
        #expect(batch.names.first?.exerciseID == "good-morning")
        #expect(batch.names.first?.isOwn == false)
        #expect(importer.move(try #require(batch.names.first), in: batch, to: "good-morning").isEmpty)
    }

    @Test("a name moved back to the lifter's own gets one, which Undo takes out")
    func movedToOwn() throws {
        let batch = try batch()
        _ = importer.move(try #require(batch.names.first), in: batch, to: "good-morning")
        _ = importer.move(try #require(batch.names.first), in: batch, to: ImportAnswers.ownExercise)
        let made = try container.mainContext.fetch(FetchDescriptor<CustomExercise>())
        #expect(made.map(\.name) == ["Hangboard Repeaters"])
        #expect(try entries("good-morning").isEmpty)
        importer.undo(batch)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<CustomExercise>()) == 0)
    }

    @Test("Done keeps the answers, so the next file from that app asks nothing")
    func confirmed() throws {
        let first = try batch()
        _ = importer.move(try #require(first.names.first), in: first, to: "good-morning")
        importer.confirmNames(in: first)
        #expect(first.names.isEmpty)
        #expect(try container.mainContext.fetch(HistoryImporter.unchecked).isEmpty)
        let later = HistoryImporterTests.text.replacing("2024-", with: "2025-")
        #expect(try batch(later, named: "b.csv").names.isEmpty)
        #expect(try entries("good-morning").count == 2)
    }

    @Test("MacroFactor's halved dumbbell loads are whole again on a barbell lift, and the other way round")
    func loads() throws {
        let dumbbell = try #require(Catalog.exercise("dumbbell-bench-press"))
        let barbell = try #require(Catalog.exercise("barbell-bench-press"))
        #expect(HistoryImporter.loadFactor(from: dumbbell, to: barbell) == 2)
        #expect(HistoryImporter.loadFactor(from: nil, to: dumbbell) == 0.5)
        #expect(HistoryImporter.loadFactor(from: barbell, to: nil) == 1)
    }
}
