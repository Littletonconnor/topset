import Contracts
import Foundation
import SwiftData
import Testing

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
