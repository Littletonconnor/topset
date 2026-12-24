import Contracts
import Foundation
import Testing
import Training

@testable import Store

@MainActor
@Suite("Block check-in")
struct BlockCheckInTests {
    static func checkIn(changes: [BlockCheckIn.Change] = []) -> BlockCheckIn {
        BlockCheckIn(
            programID: "prg_1", programName: "Upper Lower", weeks: 5, endsOn: ProgramBookTests.day(6),
            startsOn: ProgramBookTests.day(7), changes: changes)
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

    @Test("rows read as the canvas draws them")
    func rows() {
        #expect(Self.moreSets.line == "Chest: 12 → 14 sets a week")
        #expect(Self.newReps.line == "Incline: 6–8 → 10–15 reps")
        #expect(!Self.unpicked.isReady)
    }

    @Test("the last day is a weekday in the week ahead, and today on the day")
    func ends() {
        let next = Self.checkIn()
        #expect(next.endsText(now: ProgramBookTests.day(6)) == "today")
        #expect(
            next.endsText(now: ProgramBookTests.day(2)) == next.endsOn.formatted(.dateTime.weekday(.wide)))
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
