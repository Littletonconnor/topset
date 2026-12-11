import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Importing history")
struct HistoryImporterTests {
    let container: ModelContainer
    let importer: HistoryImporter

    static let text = """
        Date,Workout Name,Duration,Exercise Name,Set Order,Weight,Reps,Distance,Seconds,Notes,Workout Notes,RPE
        2024-03-02 07:41:12,Push,1h,Bench Press (Barbell),1,185,8,0,0,,,8
        2024-03-02 07:41:12,Push,1h,Bench Press (Barbell),2,185,7,0,0,,,9
        2024-03-02 07:41:12,Push,1h,Zercher Carry,1,135,20,0,0,,,
        2024-03-09 07:41:12,Push,1h,Bench Press (Barbell),1,190,8,0,0,,,8.5
        """

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        importer = HistoryImporter(context: container.mainContext)
        _ = Profile(context: container.mainContext).create(
            name: "", account: .init(email: nil, appleUserID: nil), goal: .strength, experience: .intermediate)
    }

    private func workouts() throws -> [Workout] {
        try container.mainContext.fetch(FetchDescriptor<Workout>())
    }

    @Test("an import adds finished workouts, queues them, makes unknown exercises and sets bests")
    func apply() throws {
        let file = try HistoryFile.read(Self.text, unit: .pounds)
        #expect(importer.preview(file).newExercises == ["Zercher Carry"])
        let batch = try #require(importer.apply(file, fileName: "strong.csv"))
        #expect(batch.workoutCount == 2)
        let saved = try workouts()
        #expect(saved.count == 2)
        #expect(saved.allSatisfy { $0.status == .completed && $0.importID == batch.id })
        let queued = try container.mainContext.fetch(FetchDescriptor<OutboxEntry>())
        #expect(queued.filter { $0.kind == .putSession }.count == 2)
        #expect(queued.contains { $0.kind == .putExercise })
        let stats = try #require(ExerciseStatsQuery.stats(for: "barbell-bench-press", in: container.mainContext))
        #expect(stats.lastSets.first?.loadLb == 190)
        #expect(stats.bestE1RMLb != nil)
    }

    @Test("the same file again brings nothing new")
    func duplicates() throws {
        let file = try HistoryFile.read(Self.text, unit: .pounds)
        try #require(importer.apply(file, fileName: "strong.csv") != nil)
        #expect(importer.preview(file).duplicates == 2)
        #expect(importer.apply(file, fileName: "again.csv") == nil)
    }

    @Test("undo removes the workouts, queues their deletes and forgets their figures")
    func undo() throws {
        let file = try HistoryFile.read(Self.text, unit: .pounds)
        let batch = try #require(importer.apply(file, fileName: "strong.csv"))
        importer.undo(batch)
        #expect(try workouts().isEmpty)
        let queued = try container.mainContext.fetch(FetchDescriptor<OutboxEntry>())
        #expect(queued.filter { $0.kind == .deleteSession }.count == 2)
        #expect(ExerciseStatsQuery.stats(for: "barbell-bench-press", in: container.mainContext) == nil)
        #expect(try container.mainContext.fetch(FetchDescriptor<ImportBatch>()).isEmpty)
    }
}
