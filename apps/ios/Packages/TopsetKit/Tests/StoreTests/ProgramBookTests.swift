import Contracts
import Foundation
import Store
import SwiftData
import Testing

@MainActor
@Suite("Program book")
struct ProgramBookTests {
    let container: ModelContainer
    let book: ProgramBook

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = ProgramBook(context: container.mainContext)
    }

    static func slot(_ key: String, _ exercise: String, load: Double) -> Prescription {
        Prescription(
            slotKey: key, exerciseID: exercise, sets: 3, reps: WireRange(min: 6, max: 8), target: .load(lb: load),
            rpe: WireRange(min: 8, max: 8), restSeconds: 120)
    }

    static let plan = ProgramSpec(
        name: "Upper/Lower", goal: "muscle", weeks: 8, deload: PlanDeload(weeks: [6]),
        days: [
            ProgramDay(
                dayKey: "", name: "Push A", weekday: .wed,
                prescriptions: [
                    slot("", "barbell-bench-press", load: 185), slot("", "incline-dumbbell-bench-press", load: 65),
                ])
        ])

    func changes() throws -> [ChangeEntry] {
        try container.mainContext.fetch(ProgramQuery.changes())
    }

    func proposal(_ payload: ProposalRecord.Payload, expires: Date = .distantFuture) throws -> Proposal {
        let record = ProposalRecord(
            id: ProposalID(), createdAt: .now, author: Actor(kind: .ai, connectionId: "con_x", name: "Claude"),
            programID: nil, title: "Swap incline for low-incline barbell",
            reason: "Incline DB stuck at 65 × 10 for three sessions.",
            diff: ProposalDiff(fromVersion: 1, toVersion: 2, effectiveFromWeek: 2, items: [], unchanged: nil),
            status: .pending, expiresAt: expires, payload: payload)
        let proposal = Proposal(record)
        container.mainContext.insert(proposal)
        return proposal
    }

    @Test("starting a program fills its keys, writes version 1 and logs it")
    func start() throws {
        let program = book.start(Self.plan, startOn: .now)
        #expect(book.activeProgram()?.id == program.id)
        #expect(program.current?.number == 1)
        #expect(program.current?.plan.days.first?.dayKey == "push-a")
        #expect(program.current?.plan.days.first?.prescriptions.map(\.slotKey) == ["push-a.1", "push-a.2"])
        #expect(try changes().first?.title == "You: version 1")
    }

    @Test("a new program moves the old one to Your programs")
    func replaces() {
        let first = book.start(Self.plan, startOn: .now)
        let second = book.start(Self.plan, startOn: .now)
        #expect(first.status == .inactive)
        #expect(book.activeProgram()?.id == second.id)
    }

    @Test("saving an edit writes the next version; saving no change writes none")
    func save() throws {
        let program = book.start(Self.plan, startOn: .now)
        let current = try #require(program.current?.plan)
        #expect(book.save(current, to: program) == nil)
        let edited = try current.applying([.updatePrescription(slotKey: "push-a.1", set: PrescriptionPatch(sets: 4))])
        let version = try #require(book.save(edited, to: program))
        #expect(version.number == 2)
        #expect(version.summary == "Changed Barbell Bench Press in Push A")
        #expect(program.current?.plan.prescription("push-a.1")?.sets == 4)
    }

    @Test("undo writes a new version with the older plan")
    func undo() throws {
        let program = book.start(Self.plan, startOn: .now)
        let current = try #require(program.current?.plan)
        book.save(try current.applying([.removeExercise(slotKey: "push-a.2")]), to: program)
        let edit = try #require(try changes().first { $0.action == .versionCreated })
        book.undo(edit)
        #expect(program.current?.number == 3)
        #expect(program.current?.plan == program.versions.first { $0.number == 1 }?.plan)
        #expect(edit.revertedAt != nil)
        #expect(!edit.isUndoable)
    }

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
        #expect(queued.map(\.key) == ["accept_proposal:\(draft.id)"])
    }

    @Test("accepting a new program starts it")
    func acceptNew() throws {
        let draft = try proposal(.newProgram(Self.plan))
        try book.accept(draft)
        #expect(book.activeProgram()?.origin == "Claude")
        #expect(book.activeProgram()?.originText == "Built by Claude")
    }

    @Test("an expired draft can't be accepted")
    func expired() throws {
        let draft = try proposal(.newProgram(Self.plan), expires: .distantPast)
        #expect(throws: ProgramBookError.notPending) { try book.accept(draft) }
    }

    @Test("undoing a rejection offline brings the draft back and sends nothing")
    func undoReject() throws {
        let draft = try proposal(.newProgram(Self.plan))
        book.reject(draft)
        #expect(draft.status == .rejected)
        let rejection = try #require(try changes().first { $0.action == .proposalRejected })
        book.undo(rejection)
        #expect(draft.status == .pending)
        #expect(try container.mainContext.fetch(FetchDescriptor<OutboxEntry>()).isEmpty)
    }

    @Test("a rejection the server already has can't be undone on the phone")
    func undoSentReject() throws {
        let draft = try proposal(.newProgram(Self.plan))
        book.reject(draft)
        // The sync sent it: the outbox is empty and the entry is marked.
        try container.mainContext.delete(model: OutboxEntry.self)
        let rejection = try #require(try changes().first { $0.action == .proposalRejected })
        rejection.sentAt = .now
        #expect(!rejection.isUndoable)
        book.undo(rejection)
        #expect(draft.status == .rejected)
        #expect(rejection.revertedAt == nil)
    }

    @Test("undoing a new program brings back the one it replaced")
    func undoStart() throws {
        let first = book.start(Self.plan, startOn: .now)
        let second = book.start(Self.plan, startOn: .now)
        let created = try #require(try changes().first { $0.programID == second.id && $0.action == .programCreated })
        book.undo(created)
        #expect(second.status == .inactive)
        #expect(book.activeProgram()?.id == first.id)
    }
}
