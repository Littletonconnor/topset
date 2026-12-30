import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

struct SyncEngineLibraryTests {
    @Test func namesTheAIBehindARestoredVersion() {
        let claude = Actor(kind: .ai, connectionId: "con_01JBY4C8T2D6G0H3K5M7N9P1QR", name: "Claude")
        #expect(SyncEngine.authorName(claude, fallback: "AI") == "Claude")
        #expect(SyncEngine.authorName(Actor(kind: .import, name: "Strong import"), fallback: "You") == "Strong import")
    }

    @Test func keepsTheFallbackForTheLifterOrWhenTheServerDoesNotSay() {
        #expect(SyncEngine.authorName(.you, fallback: "AI") == "AI")
        #expect(SyncEngine.authorName(nil, fallback: "You") == "You")
    }
}

/// Deleted programs stay deleted when the server's list is read back.
@MainActor
@Suite("Sync engine: programs read back")
struct SyncEngineProgramMergeTests {
    let container: ModelContainer
    let book: ProgramBook

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = ProgramBook(context: container.mainContext)
    }

    private func record(_ id: String) throws -> ProgramRecord {
        let header = ProgramRecord.Header(
            id: try #require(ProgramID(rawValue: id)), name: "Strength 4-day", goal: "strength", status: .active,
            startedOn: "2026-12-14", endedOn: nil, origin: .ai, createdAt: .now)
        return ProgramRecord(program: header, versions: [], overrides: [])
    }

    private var programIDs: [String] {
        ((try? container.mainContext.fetch(FetchDescriptor<Program>())) ?? []).map(\.id)
    }

    private func markAllSent() throws {
        for version in try container.mainContext.fetch(FetchDescriptor<ProgramVersion>()) {
            version.sentAt = .now
        }
        for entry in try container.mainContext.fetch(FetchDescriptor<ChangeEntry>()) {
            entry.sentAt = .now
        }
        try container.mainContext.delete(model: OutboxEntry.self)
        try container.mainContext.save()
    }

    @Test("a program deleted here whose delete is still queued doesn't come back")
    func pendingDeleteStaysDeleted() async throws {
        let program = book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        let id = program.id
        try markAllSent()
        book.delete(program)

        await SyncEngine(modelContainer: container).mergePrograms([try record(id)], at: .now)

        #expect(programIDs.isEmpty)
    }

    @Test("a program the server stored and no longer lists is removed here")
    func deletedOnServerGoes() async throws {
        book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        try markAllSent()

        await SyncEngine(modelContainer: container).mergePrograms([], at: .now)

        #expect(programIDs.isEmpty)
    }

    @Test("a program the server hasn't stored yet stays")
    func unsentStays() async throws {
        let program = book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)

        await SyncEngine(modelContainer: container).mergePrograms([], at: .now)

        #expect(programIDs == [program.id])
    }

    @Test("a program with a change-log line the server hasn't heard stays")
    func unsentChangeStays() async throws {
        let program = book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        try markAllSent()
        book.stop(program)
        try container.mainContext.delete(model: OutboxEntry.self)
        try container.mainContext.save()

        await SyncEngine(modelContainer: container).mergePrograms([], at: .now)

        #expect(programIDs == [program.id])
    }

    @Test("a program the server lists stays")
    func listedStays() async throws {
        let program = book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        try markAllSent()

        await SyncEngine(modelContainer: container).mergePrograms([try record(program.id)], at: .now)

        #expect(programIDs == [program.id])
    }
}

/// A change to today that the server accepted for the lifter, whose AI says it is in.
@MainActor
@Suite("Sync engine: a change accepted without asking")
struct SyncEngineAcceptedChangeTests {
    let programs: ProgramBookTests
    let engine: SyncEngine

    init() throws {
        programs = try ProgramBookTests()
        engine = SyncEngine(modelContainer: programs.container)
    }

    /// The program as the server lists it, with the bench at 155 today.
    private func record(
        _ program: Program, week: Int, id: SessionOverrideID = SessionOverrideID(), deletedAt: Date? = nil
    ) throws -> ProgramRecord {
        let header = ProgramRecord.Header(
            id: try #require(ProgramID(rawValue: program.id)), name: program.name, goal: "muscle", status: .active,
            startedOn: program.startedOn, endedOn: nil, origin: .ai, createdAt: .now)
        let lighter = SessionOverrideRecord(
            id: id, week: week, dayKey: "push-a",
            changes: [.setLoad(slotKey: "push-a.1", loadLb: 155)],
            proposalID: ProposalID(), createdAt: .now, deletedAt: deletedAt)
        return ProgramRecord(program: header, versions: [], overrides: [lighter])
    }

    private func running() throws -> (program: Program, week: Int, workout: Workout) {
        let program = programs.book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        let workout = WorkoutLog(context: programs.container.mainContext)
            .start(try #require(program.current?.plan.days.first), for: nil)
        return (program, try #require(program.calendar?.week(of: .now)), workout)
    }

    @Test("it reaches the workout under way, once")
    func reachesTheWorkout() async throws {
        let (program, week, workout) = try running()
        let server = try record(program, week: week)
        await engine.mergePrograms([server], at: .now)
        let sync = SyncService(container: programs.container)
        sync.applyToRunningWorkout(await engine.takePulledChanges())
        let bench = try #require(workout.orderedExercises.first)
        #expect(bench.orderedSets.filter(\.type.isWork).allSatisfy { $0.loadLb == 155 })
        await engine.mergePrograms([server], at: .now)
        #expect(await engine.takePulledChanges().isEmpty)
    }

    @Test("undone on another phone, it leaves the workout under way")
    func undoneElsewhere() async throws {
        let (program, week, workout) = try running()
        let id = SessionOverrideID()
        let sync = SyncService(container: programs.container)
        await engine.mergePrograms([try record(program, week: week, id: id)], at: .now)
        sync.applyToRunningWorkout(await engine.takePulledChanges())
        #expect(workout.orderedExercises.first?.targetLoadLb == 155)
        await engine.mergePrograms([try record(program, week: week, id: id, deletedAt: .now)], at: .now)
        sync.applyToRunningWorkout(await engine.takePulledChanges())
        let bench = try #require(workout.orderedExercises.first)
        #expect(bench.orderedSets.filter(\.type.isWork).allSatisfy { $0.loadLb == 185 })
    }

    @Test("a workout started after it arrived opened with it, and isn't changed again")
    func startedAfter() async throws {
        let (program, week, workout) = try running()
        await engine.mergePrograms([try record(program, week: week)], at: .now)
        workout.startedAt = .now
        let sync = SyncService(container: programs.container)
        sync.applyToRunningWorkout(await engine.takePulledChanges())
        #expect(workout.orderedExercises.first?.targetLoadLb == 185)
    }

    @Test("a phone getting the program back hears nothing new")
    func restored() async throws {
        let (program, week, _) = try running()
        let server = try record(program, week: week)
        let fresh = SyncEngine(modelContainer: try TopsetStore.makeContainer(inMemory: true))
        await fresh.mergePrograms([server], at: .now)
        #expect(await fresh.takePulledChanges().isEmpty)
    }

    @Test("programs are read again at once, but not for a draft accepted on this phone")
    func readsAgain() async throws {
        let adjustment = SessionAdjustment(
            date: LocalDate.string(for: .now), dayKey: "push-a", changes: [.scaleLoad(slotKey: nil, pct: -10)])
        let proposal = try programs.proposal(.sessionAdjustment(adjustment))
        var record = try #require(proposal.record)
        record.status = .accepted
        proposal.decidedAt = .now
        try programs.container.mainContext.save()
        await engine.take(ProposalList(proposals: [record]))
        #expect(await !engine.libraryIsBehind)
        record.id = ProposalID()
        await engine.take(ProposalList(proposals: [record]))
        #expect(await engine.libraryIsBehind)
    }
}
