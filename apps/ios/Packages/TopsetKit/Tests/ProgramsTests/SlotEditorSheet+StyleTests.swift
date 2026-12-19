import Contracts
import Testing

@testable import Programs

@MainActor
@Suite("Style in Sets and reps")
struct SlotEditorSheetStyleTests {
    @Test("the footer names the sets that drop and by how much")
    func note() {
        #expect(SlotEditorSheet.backOffNote(sets: 3, pct: 10) == "Set 1 is the heaviest. Sets 2 and 3 are 10% lighter.")
        #expect(SlotEditorSheet.backOffNote(sets: 2, pct: 15) == "Set 1 is the heaviest. Set 2 is 15% lighter.")
        #expect(SlotEditorSheet.backOffShares == [5, 10, 15, 20])
    }

    @Test("picking a style fills its settings and clears the last style's; back-offs need two sets")
    func styles() {
        let slot = Prescription(
            slotKey: "a.1", exerciseID: "leg-extension", sets: 3, reps: WireRange(min: 10, max: 12), target: .rpe)
        let restPause = SlotEditorSheet.styled(slot, .restPause)
        #expect(restPause.miniSets == 2)
        #expect(restPause.pauseSeconds == 15)
        let drop = SlotEditorSheet.styled(restPause, .drop)
        #expect(drop.miniSets == 2)
        #expect(drop.pauseSeconds == nil)
        #expect(drop.dropPct == 20)
        let myo = SlotEditorSheet.styled(drop, .myoReps)
        #expect(myo.miniSets == nil)
        #expect(myo.dropPct == nil)
        #expect(myo.pauseSeconds == 5)
        #expect(SlotEditorSheet.styles(sets: 1) == [.straight, .restPause, .myoReps, .drop])
        #expect(SlotEditorSheet.clearingStyle(myo, takes: false).scheme == .straight)
        #expect(SlotEditorSheet.clearingStyle(myo, takes: true) == myo)
    }

    @Test("an AI's share stays on offer, and a slot down to one set drops its back-offs")
    func edges() {
        #expect(SlotEditorSheet.backOffShares(including: 12) == [5, 10, 12, 15, 20])
        #expect(SlotEditorSheet.backOffShares(including: 10) == [5, 10, 15, 20])
        var slot = Prescription(
            slotKey: "a.1", exerciseID: "back-squat", sets: 1, reps: WireRange(min: 5, max: 5), target: .rpe)
        slot.scheme = .topBackoff
        slot.backoffPct = 10
        let cleared = SlotEditorSheet.clearingStyle(slot, takes: true)
        #expect(cleared.scheme == .straight)
        #expect(cleared.backoffPct == nil)
        slot.sets = 3
        #expect(SlotEditorSheet.clearingStyle(slot, takes: true) == slot)
    }
}
