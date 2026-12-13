import Contracts
import Foundation
import Store
import SwiftData
import Testing

extension ProgramBookTests {
    @Test("accepting a change applies its ops and queues the server")
    func acceptChange() throws {
        let program = book.start(Self.plan, startOn: .now)
        let draft = try proposal(
            .programChange(
                ProgramChange(
                    programID: program.id, baseVersion: 1, effectiveFromWeek: 2,
                    changes: [
                        .swapExercise(slotKey: "push-a.2", exerciseID: "low-incline-barbell-bench-press", with: nil)
                    ])))
        try book.accept(draft)
        #expect(draft.status == .accepted)
        #expect(program.current?.number == 2)
        #expect(program.current?.authorName == "Claude")
        #expect(program.current?.effectiveFromWeek == 2)
        #expect(program.current?.plan.prescription("push-a.2")?.exerciseID == "low-incline-barbell-bench-press")
        let queued = try container.mainContext.fetch(FetchDescriptor<OutboxEntry>())
        #expect(queued.contains { $0.key == "accept_proposal:\(draft.id)" })
        #expect(throws: ProgramBookError.notPending) { try book.accept(draft) }
    }

    @Test("an edited accept writes the AI's version as the server will, then the edits as the lifter's own")
    func acceptEdited() throws {
        let program = book.start(Self.plan, startOn: .now)
        let swap = ChangeOp.swapExercise(slotKey: "push-a.2", exerciseID: "low-incline-barbell-bench-press", with: nil)
        let draft = try proposal(
            .programChange(ProgramChange(programID: program.id, baseVersion: 1, effectiveFromWeek: 2, changes: [swap])))
        let (_, after) = book.preview(draft)
        let edited = try #require(after).applying([
            .updatePrescription(slotKey: "push-a.1", set: PrescriptionPatch(sets: 4))
        ])
        try book.accept(draft, editedPlan: edited)
        let versions = program.versions.sorted { $0.number < $1.number }
        #expect(versions.map(\.number) == [1, 2, 3])
        #expect(versions[1].authorName == "Claude")
        #expect(!versions[1].editedByUser)
        #expect(versions[1].plan.prescription("push-a.1")?.sets == 3)
        #expect(versions[2].editedByUser)
        #expect(versions[2].plan.prescription("push-a.1")?.sets == 4)
        let queued = try container.mainContext.fetch(FetchDescriptor<OutboxEntry>())
        #expect(Set(queued.map(\.key)) == ["accept_proposal:\(draft.id)", "put_program:\(program.id)"])
    }

    @Test("accepting a new program starts it")
    func acceptNew() throws {
        let draft = try proposal(.newProgram(Self.plan))
        try book.accept(draft)
        #expect(book.activeProgram()?.origin == "Claude")
        #expect(book.activeProgram()?.originText == "Built by Claude")
    }

    @Test("a new program's preview gives every exercise its own key, as the review lists them")
    func previewNewKeysSlots() throws {
        let draft = try proposal(.newProgram(Self.plan))
        let after = try #require(book.preview(draft).after)
        let slots = after.days.flatMap { $0.prescriptions.map(\.slotKey) }
        #expect(slots == ["push-a.1", "push-a.2"])
        #expect(
            after.days.flatMap { $0.prescriptions.map(\.exerciseID) } == [
                "barbell-bench-press", "incline-dumbbell-bench-press",
            ])
    }

    @Test("an accepted new program keeps the id the server gave it")
    func acceptNewKeepsID() throws {
        let id = ProgramID()
        let draft = try proposal(.newProgram(Self.plan), programID: id.rawValue)
        try book.accept(draft)
        #expect(book.activeProgram()?.id == id.rawValue)
    }

    @Test("an accepted session adjustment becomes that week's override, and Undo takes it away")
    func acceptAdjustment() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let adjustment = SessionAdjustment(
            date: LocalDate.string(for: .now), dayKey: "push-a", changes: [.scaleLoad(slotKey: nil, pct: -10)])
        let draft = try proposal(.sessionAdjustment(adjustment), programID: program.id)
        try book.accept(draft)
        let override = try #require(program.overrides.first)
        #expect(override.proposalID == draft.id)
        #expect(override.changes == adjustment.changes)
        let entry = try #require(try changes().first { $0.action == .adjustmentAccepted })
        #expect(entry.overrideID == override.id)
        book.undo(entry)
        #expect(!override.isActive)
        #expect(override.sentAt == nil)
    }

    @Test("a rejection keeps your note for the AI, trimmed, and the change log shows it")
    func rejectWithNote() throws {
        let draft = try proposal(.newProgram(Self.plan))
        book.reject(draft, note: "  Too much volume ")
        #expect(draft.decisionNote == "Too much volume")
        let entry = try #require(try changes().first { $0.action == .proposalRejected })
        #expect(entry.detail.hasSuffix("“Too much volume”"))
        let blank = try proposal(.newProgram(Self.plan))
        book.reject(blank, note: "   ")
        #expect(blank.decisionNote == nil)
    }

    @Test("an expired draft can't be accepted")
    func expired() throws {
        let draft = try proposal(.newProgram(Self.plan), expires: .distantPast)
        #expect(throws: ProgramBookError.notPending) { try book.accept(draft) }
    }
}
