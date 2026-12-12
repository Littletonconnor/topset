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
        2024-03-02 07:41:12,Push,1h,Hangboard Repeaters,1,135,20,0,0,,,
        2024-03-09 07:41:12,Push,1h,Bench Press (Barbell),1,190,8,0,0,,,8.5
        """

    /// Name answers kept apart from the app's own, so tests don't share them.
    let defaults: UserDefaults

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        let suite = "import-tests-\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suite))
        importer = HistoryImporter(context: container.mainContext, defaults: defaults)
        _ = Profile(context: container.mainContext).create(
            name: "", account: .init(email: nil, appleUserID: nil), goal: .strength, experience: .intermediate)
    }

    private func workouts() throws -> [Workout] {
        try container.mainContext.fetch(FetchDescriptor<Workout>())
    }

    @Test("an import adds finished workouts, queues them, makes unknown exercises and sets bests")
    func apply() throws {
        let file = try HistoryFile.read(Self.text, unit: .pounds)
        #expect(importer.preview(file).newExercises == ["Hangboard Repeaters"])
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
        #expect(try container.mainContext.fetch(FetchDescriptor<CustomExercise>()).isEmpty)
        #expect(queued.contains { $0.kind == .deleteExercise })
        #expect(!queued.contains { $0.kind == .putExercise })
    }

    @Test("undo keeps an exercise the import made once a workout of the lifter's own uses it")
    func undoKeepsUsedExercise() throws {
        let file = try HistoryFile.read(Self.text, unit: .pounds)
        let batch = try #require(importer.apply(file, fileName: "strong.csv"))
        let made = try #require(try container.mainContext.fetch(FetchDescriptor<CustomExercise>()).first)
        let later = try HistoryFile.read(
            "started_at,workout,exercise_id,exercise,set,type,load_lb,reps\n"
                + "2024-05-01T07:00:00Z,Pull,\(made.id),Hangboard Repeaters,1,working,95,10\n")
        try #require(importer.apply(later, fileName: "own.csv") != nil)
        importer.undo(batch)
        #expect(try container.mainContext.fetch(FetchDescriptor<CustomExercise>()).map(\.id) == [made.id])
    }

    @Test("the background import writes the same workouts and returns the batch")
    func background() async throws {
        let file = try HistoryFile.read(Self.text, unit: .pounds)
        let batch = try #require(await importer.importInBackground(file, fileName: "strong.csv"))
        #expect(batch.workoutCount == 2)
        #expect(try workouts().count == 2)
        #expect(try workouts().allSatisfy { $0.importID == batch.id })
        #expect(ExerciseStatsQuery.stats(for: "barbell-bench-press", in: container.mainContext) != nil)
    }

    @Test("the same workout from another app, with no start time, is a duplicate; a different day's isn't")
    func acrossApps() throws {
        try #require(importer.apply(try HistoryFile.read(Self.text, unit: .pounds), fileName: "strong.csv") != nil)
        let other = """
            Date,Workout,Exercise,Weight (lbs),Reps
            2024-03-02,Push,Bench Press (Barbell),185,8
            2024-03-02,Push,Bench Press (Barbell),185,7
            2024-03-02,Push,Hangboard Repeaters,135,20
            2024-03-05,Push,Bench Press (Barbell),185,8
            """
        let preview = importer.preview(try HistoryFile.read(other))
        #expect(preview.duplicates == 1)
        #expect(preview.summary.workouts == 1)
    }

    @Test("MacroFactor's two-dumbbell loads are halved to one dumbbell's weight")
    func halved() throws {
        let text = """
            Date,Workout Duration,Workout,Exercise,Exercise Base Weight (lbs),Set Type,Weight (lbs),Reps,RIR
            2026-12-01,3600,PPL (Push),Dumbbell Bench Press,,Standard Set,100,8,2
            2026-12-01,3600,PPL (Push),Bench Press (Barbell),,Standard Set,185,8,2
            """
        let file = try HistoryFile.read(text)
        #expect(file.source == .macroFactor)
        try #require(importer.apply(file, fileName: "mf.csv") != nil)
        let exercises = try workouts().flatMap(\.exercises)
        let dumbbell = try #require(exercises.first { $0.exerciseID == "dumbbell-bench-press" })
        let barbell = try #require(exercises.first { $0.exerciseID == "barbell-bench-press" })
        #expect(dumbbell.orderedSets.first?.loadLb == 50)
        #expect(barbell.orderedSets.first?.loadLb == 185)
    }

    @Test("the preview shows each main lift's starting e1RM and the set behind it")
    func starting() throws {
        let preview = importer.preview(try HistoryFile.read(Self.text, unit: .pounds))
        let bench = try #require(preview.starting.first)
        #expect(preview.starting.count == 1)
        #expect(bench.exerciseID == "barbell-bench-press")
        #expect(bench.e1rmLb == 247)
        #expect(bench.loadLb == 185)
        #expect(bench.reps == 8)
    }

    @Test("an answer on Check names is used and saved, so the next file doesn't ask")
    func answered() throws {
        let saved = ImportAnswers(source: .strong, defaults: defaults)
        let file = try HistoryFile.read(Self.text, unit: .pounds)
        try #require(
            importer.apply(file, fileName: "a.csv", resolutions: ["Hangboard Repeaters": "good-morning"])
                != nil)
        #expect(try workouts().flatMap(\.exercises).contains { $0.exerciseID == "good-morning" })
        #expect(saved.answer(for: "Hangboard Repeaters") == "good-morning")
        #expect(importer.preview(file).newExercises.isEmpty)
    }

    @Test("a file with no unit reads as kilograms when its loads are about 1/2.2 of the phone's")
    func unitFromHistory() throws {
        try #require(importer.apply(try HistoryFile.read(Self.text, unit: .pounds), fileName: "strong.csv") != nil)
        let metric = """
            Date,Workout Name,Exercise Name,Set Order,Weight,Reps
            2024-04-02 07:00:00,Push,Bench Press (Barbell),1,85,8
            """
        let file = try HistoryFile.read(metric)
        #expect(file.needsUnit)
        #expect(importer.unitFromHistory(file) == .kilograms)
        let same = try HistoryFile.read(metric.replacing(",85,", with: ",190,"))
        #expect(importer.unitFromHistory(same) == .pounds)
    }
}
