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

    /// The Monday of this week, so the program is in its first week today.
    static var thisMonday: Date {
        ProgramCalendar.nextMonday(after: Calendar.current.date(byAdding: .day, value: -6, to: .now) ?? .now)
    }

    func changes() throws -> [ChangeEntry] {
        try container.mainContext.fetch(ProgramQuery.changes())
    }

    func proposal(
        _ payload: ProposalRecord.Payload, programID: String? = nil, expires: Date = .distantFuture
    ) throws -> Proposal {
        let record = ProposalRecord(
            id: ProposalID(), createdAt: .now, author: Actor(kind: .ai, connectionId: "con_x", name: "Claude"),
            programID: programID, title: "Swap incline for low-incline barbell",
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

    @Test("going back to an older version saves its plan as the next version and names it")
    func restore() throws {
        let program = book.start(Self.plan, startOn: .now)
        let first = try #require(program.current)
        book.save(try first.plan.applying([.removeExercise(slotKey: "push-a.2")]), to: program)
        let second = try #require(program.current)
        #expect(book.entry(creating: second, of: program)?.action == .versionCreated)
        #expect(book.entry(creating: first, of: program)?.action == .programCreated)
        let back = try #require(book.restore(first, of: program))
        #expect(back.number == 3)
        #expect(back.summary == "Back to version 1")
        #expect(back.plan == first.plan)
        #expect(book.restore(first, of: program) == nil)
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

    @Test("undoing a rejection the server already has reopens the draft and asks the server to")
    func undoSentReject() throws {
        let draft = try proposal(.newProgram(Self.plan))
        book.reject(draft)
        // The sync sent it: the outbox is empty and the entry is marked.
        try container.mainContext.delete(model: OutboxEntry.self)
        let rejection = try #require(try changes().first { $0.action == .proposalRejected })
        rejection.sentAt = .now
        #expect(rejection.isUndoable)
        book.undo(rejection)
        #expect(draft.status == .pending)
        let undo = try #require(try changes().first { $0.action == .undone })
        #expect(undo.revertOf == rejection.id)
        let queued = try container.mainContext.fetch(FetchDescriptor<OutboxEntry>())
        #expect(queued.map(\.key) == ["undo_change:\(rejection.id)"])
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
