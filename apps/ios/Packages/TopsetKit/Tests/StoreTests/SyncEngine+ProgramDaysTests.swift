import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

/// Workouts that came back from the account without their program day get it
/// back, so a sign-in never resets a program's progress.
@MainActor
@Suite("Sync engine: linking program days")
struct SyncEngineProgramDaysTests {
    let container: ModelContainer
    let engine: SyncEngine
    let book: ProgramBook
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        engine = SyncEngine(modelContainer: container)
        book = ProgramBook(context: container.mainContext)
        log = WorkoutLog(context: container.mainContext)
    }

    static func daysAgo(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .now
    }

    /// A finished workout with one logged bench set and no program, as a restore writes one.
    func finished(_ name: String, at date: Date) throws -> Workout {
        let workout = log.start(name: name, at: date)
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let set = try #require(entry.orderedSets.first)
        log.update(set, loadLb: 185, reps: 8)
        log.log(set, via: .row, restSeconds: 0, at: date)
        _ = log.finish(workout, at: date.addingTimeInterval(3600))
        return workout
    }

    /// The program from the program book tests, started three days ago.
    func program() -> Program {
        book.start(ProgramBookTests.plan, startOn: Self.daysAgo(3), at: Self.daysAgo(3))
    }

    /// The workout as another context reads it, after the engine saved.
    func stored(_ id: String) throws -> Workout {
        let context = ModelContext(container)
        return try #require(try context.fetch(FetchDescriptor<Workout>(predicate: #Predicate { $0.id == id })).first)
    }

    func queued() throws -> Set<String> {
        let put = OutboxEntry.Kind.putSession.rawValue
        let entries = try ModelContext(container).fetch(FetchDescriptor<OutboxEntry>())
        return Set(entries.filter { $0.key.hasPrefix(put) }.map(\.recordID))
    }

    func clearOutbox() throws {
        try container.mainContext.delete(model: OutboxEntry.self)
        try container.mainContext.save()
    }

    @Test("a workout named as the day was then becomes that day, with its slot, and is sent again")
    func linksByOldName() async throws {
        let program = program()
        let workout = try finished("Push A", at: Self.daysAgo(2))
        var renamed = try #require(program.current?.plan)
        renamed.days[0].name = "Upper: bench focus"
        try #require(book.save(renamed, to: program, at: Self.daysAgo(1)) != nil)
        try clearOutbox()

        #expect(await engine.linkProgramDays() == 1)
        let linked = try stored(workout.id)
        #expect(linked.programID == program.id)
        #expect(linked.dayKey == "push-a")
        #expect(linked.orderedExercises.first?.slotKey == "push-a.1")
        #expect(try queued() == [workout.id])
        #expect(await engine.linkProgramDays() == 0)
    }

    @Test("a workout before the program started, or with no day's name, stays as it is")
    func leavesOthers() async throws {
        _ = program()
        let before = try finished("Push A", at: Self.daysAgo(5))
        let other = try finished("Arms", at: Self.daysAgo(1))
        try clearOutbox()

        #expect(await engine.linkProgramDays() == 0)
        #expect(try stored(before.id).programID == nil)
        #expect(try stored(other.id).programID == nil)
        #expect(try queued().isEmpty)
    }
}
