import Contracts
import Foundation
import Testing
import Training

@testable import Store

@MainActor
@Suite("Block check-in")
struct BlockCheckInTests {
    static func checkIn(changes: [BlockCheckIn.Change] = [], kept: [String] = []) -> BlockCheckIn {
        BlockCheckIn(
            programID: "prg_1", block: 2, weeks: 5, purpose: "Build", lighterLastWeek: true,
            endsOn: ProgramBookTests.day(6), startsOn: ProgramBookTests.day(7), changes: changes, kept: kept)
    }

    static let moreSets = BlockCheckIn.Change(
        id: "sets:chest", kind: .sets(group: "Chest", from: 12, to: 14), reason: "Bench flat for 3 weeks.",
        edits: [.updatePrescription(slotKey: "push-a.1", set: PrescriptionPatch(sets: 4))])
    static let newReps = BlockCheckIn.Change(
        id: "rep_range:push-a.2",
        kind: .reps(exercise: "Incline", from: WireRange(min: 6, max: 8), to: WireRange(min: 10, max: 15)),
        reason: "Same reps for 2 blocks.",
        edits: [.updatePrescription(slotKey: "push-a.2", set: PrescriptionPatch(reps: WireRange(min: 10, max: 15)))])
    static let unpicked = BlockCheckIn.Change(
        id: "swap:push-a.2", kind: .swap(from: "Incline", to: nil), reason: "Stalled again after a reset.", edits: [])

    /// The test plan with its keys filled: push-a.1 bench, push-a.2 incline.
    static var plan: ProgramSpec {
        var plan = ProgramBookTests.plan
        plan.startOn = "2026-12-01"
        plan.days = [
            ProgramDay(
                dayKey: "push-a", name: "Push A", weekday: .wed,
                prescriptions: [
                    ProgramBookTests.slot("push-a.1", "barbell-bench-press", load: 185),
                    ProgramBookTests.slot("push-a.2", "incline-dumbbell-bench-press", load: 65),
                ])
        ]
        return plan
    }

    @Test("the next plan applies every ready change left on, from a fresh start")
    func plan() {
        let checkIn = Self.checkIn(changes: [Self.moreSets, Self.newReps, Self.unpicked])
        let next = checkIn.plan(from: Self.plan, off: ["rep_range:push-a.2"])
        let slots = next.days[0].prescriptions
        #expect(slots[0].sets == 4)
        #expect(slots[1].reps == WireRange(min: 6, max: 8))
        #expect(slots[1].exerciseID == "incline-dumbbell-bench-press")
        #expect(next.startOn == nil)
    }

    @Test("a change that no longer fits the plan is left out")
    func staleChange() {
        let stale = BlockCheckIn.Change(
            id: "sets:back", kind: .sets(group: "Back", from: 10, to: 12), reason: "Rows flat.",
            edits: [.updatePrescription(slotKey: "pull-a.1", set: PrescriptionPatch(sets: 5))])
        let next = Self.checkIn(changes: [stale, Self.moreSets]).plan(from: Self.plan, off: [])
        #expect(next.days[0].prescriptions[0].sets == 4)
    }

    @Test("the card counts only changes that are ready")
    func detail() {
        let now = ProgramBookTests.day(2)
        #expect(
            Self.checkIn().detail(now: now).hasSuffix(
                "Every muscle is progressing, so block 3 keeps the same sets and lifts."))
        #expect(
            Self.checkIn(changes: [Self.moreSets, Self.unpicked]).detail(now: now).hasSuffix(
                "1 change for block 3, based on how each lift progressed."))
        #expect(
            Self.checkIn(changes: [Self.moreSets, Self.newReps]).detail(now: now).hasSuffix(
                "2 changes for block 3, based on how each lift progressed."))
    }

    @Test("rows read as the canvas draws them")
    func rows() {
        #expect(Self.moreSets.title == "Chest")
        #expect(Self.moreSets.value == "12 → 14")
        #expect(Self.newReps.value == "6–8 → 10–15 reps")
        #expect(Self.unpicked.value == nil)
        #expect(!Self.unpicked.isReady)
        #expect(Self.checkIn().summary == "Build · 5 weeks · deload in week 5")
        #expect(
            Self.checkIn(kept: ["Back", "Quads", "Arms"]).keptLine
                == "Back, quads and arms keep their sets.")
        #expect(Self.checkIn(kept: ["Back"]).keptLine == "Back keeps its sets.")
        #expect(Self.checkIn().keptLine == nil)
    }

    @Test("a test week changes the block's length and drops its deload, with no switch")
    func weekEdits() {
        var checkIn = Self.checkIn()
        checkIn.weekEdits = [.setWeeks(1), .setDeload(nil)]
        let next = checkIn.plan(from: Self.plan, off: [])
        #expect(next.weeks == 1)
        #expect(next.deload == nil)
    }

    @Test("a review edit changes only the fields it names")
    func reviewEdit() throws {
        let op = BlockCheckIn.op(.updatePrescription(slotKey: "push-a.1", sets: 5, reps: nil, rpe: nil))
        let next = try Self.plan.applying([op])
        #expect(next.days[0].prescriptions[0].sets == 5)
        #expect(next.days[0].prescriptions[0].reps == WireRange(min: 6, max: 8))
        #expect(next.days[0].prescriptions[0].rpe == WireRange(min: 8, max: 8))
    }
}
