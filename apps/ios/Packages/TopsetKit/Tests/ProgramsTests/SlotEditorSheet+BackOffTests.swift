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
}
