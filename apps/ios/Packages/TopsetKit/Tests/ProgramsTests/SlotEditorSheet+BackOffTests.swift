import Contracts
import Testing

@testable import Programs

@MainActor
@Suite("Back-offs in Sets and reps")
struct SlotEditorSheetBackOffTests {
    @Test("the footer names the sets that drop and by how much")
    func note() {
        #expect(SlotEditorSheet.backOffNote(sets: 3, pct: 10) == "Set 1 is the heaviest. Sets 2 and 3 are 10% lighter.")
        #expect(SlotEditorSheet.backOffNote(sets: 2, pct: 15) == "Set 1 is the heaviest. Set 2 is 15% lighter.")
        #expect(SlotEditorSheet.backOffShares == [5, 10, 15, 20])
    }

    @Test("an AI's share stays on offer, and a slot down to one set drops its back-offs")
    func edges() {
        #expect(SlotEditorSheet.backOffShares(including: 12) == [5, 10, 12, 15, 20])
        #expect(SlotEditorSheet.backOffShares(including: 10) == [5, 10, 15, 20])
        var slot = Prescription(
            slotKey: "a.1", exerciseID: "back-squat", sets: 1, reps: WireRange(min: 5, max: 5), target: .rpe)
        slot.scheme = .topBackoff
        slot.backoffPct = 10
        let cleared = SlotEditorSheet.clearingBackOffs(slot, takes: false)
        #expect(cleared.scheme == .straight)
        #expect(cleared.backoffPct == nil)
        #expect(SlotEditorSheet.clearingBackOffs(slot, takes: true) == slot)
    }
}
