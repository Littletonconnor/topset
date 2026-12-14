import Testing

@testable import Home

@Suite("Records widget")
struct RecordsWidgetTests {
    @Test("a small widget shows load and reps without the RPE")
    func dropsRPE() {
        #expect(RecordsWidget.loadAndReps("65 × 11 @ 8") == "65 × 11")
        #expect(RecordsWidget.loadAndReps("BW × 12") == "BW × 12")
    }
}
