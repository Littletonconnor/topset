import Testing

@testable import Training

@Suite("House text")
struct HouseTextTests {
    @Test("pounds group by thousands and use a real minus")
    func pounds() {
        #expect(HouseText.pounds(12_400) == "12,400")
        #expect(HouseText.pounds(-9) == "\u{2212}9")
        #expect(HouseText.delta(0) == "=")
        #expect(HouseText.delta(6) == "+6")
    }

    @Test("sets read load × reps @ RPE")
    func sets() {
        #expect(HouseText.set(loadLb: 315, reps: 5, rpe: 8) == "315 × 5 @ 8")
        #expect(HouseText.set(loadLb: nil, reps: 12, rpe: nil) == "× 12")
        #expect(HouseText.day("2026-11-23") == "23 Nov")
    }
}
