import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Program upload from the phone")
struct ProgramUploadTests {
    let container: ModelContainer
    let book: ProgramBook

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = ProgramBook(context: container.mainContext)
    }

    private func log() throws -> [ChangeEntry] {
        try container.mainContext.fetch(FetchDescriptor<ChangeEntry>())
    }

    @Test("an upload carries unsent versions with their parents, and the lifter's own changes")
    func carriesUnsent() throws {
        let program = book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        let plan = try #require(program.current?.plan)
        book.save(try plan.applying([.removeExercise(slotKey: "push-a.2")]), to: program)
        let upload = try #require(program.upload(changes: try log()))
        #expect(upload.id.rawValue == program.id)
        #expect(upload.origin == .built)
        #expect(upload.versions.map(\.number) == [1, 2])
        #expect(upload.versions[1].parentVersionID == upload.versions[0].id)
        #expect(upload.changes.map(\.action) == [.programCreated, .versionCreated])
        #expect(upload.changes[1].afterVersionID == upload.versions[1].id)
        program.markSent(upload, changes: try log(), at: .now)
        #expect(!program.hasUnsent(changes: try log()))
        #expect(program.upload(changes: try log())?.versions.isEmpty == true)
    }

    @Test("a draft's acceptance goes with the accept, not the upload; its undo goes with the upload")
    func leavesDecisions() throws {
        let program = book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        let adjustment = SessionAdjustment(
            date: LocalDate.string(for: .now), dayKey: "push-a", changes: [.skipExercise(slotKey: "push-a.1")])
        let record = ProposalRecord(
            id: ProposalID(), createdAt: .now, author: Actor(kind: .ai, connectionId: "con_x", name: "Claude"),
            programID: program.id, title: "Skip bench today", reason: "Sore shoulder.",
            diff: ProposalDiff(fromVersion: nil, toVersion: nil, effectiveFromWeek: nil, items: [], unchanged: nil),
            status: .pending, expiresAt: .distantFuture, payload: .sessionAdjustment(adjustment))
        let draft = Proposal(record)
        container.mainContext.insert(draft)
        try book.accept(draft)
        let accepted = try #require(try log().first { $0.action == .adjustmentAccepted })
        book.undo(accepted)
        let upload = try #require(program.upload(changes: try log()))
        #expect(!upload.changes.contains { $0.id.rawValue == accepted.id })
        let revert = try #require(upload.changes.first { $0.action == .changeReverted })
        #expect(revert.revertOf?.rawValue == accepted.id)
        #expect(upload.overrides.first?.deletedAt != nil)
    }
}
