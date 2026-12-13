import Testing

@testable import Training

@Suite("House text")
struct HouseTextTests {
    @Test("pounds group by thousands and use a real minus")
    func pounds() {
        #expect(HouseText.load(12_400) == "12,400")
        #expect(HouseText.load(-9) == "\u{2212}9")
        #expect(HouseText.delta(0) == "=")
        #expect(HouseText.delta(6) == "+6")
    }

    @Test("kilograms keep plate fractions and read whole when whole")
    func kilograms() {
        let kg = WeightUnit.kilograms
        #expect(HouseText.load(kg.toPounds(102.5), unit: kg) == "102.5")
        #expect(HouseText.load(kg.toPounds(1000), unit: kg) == "1,000")
        #expect(HouseText.load(kg.toPounds(113.4), unit: kg, whole: true) == "113")
        #expect(HouseText.set(loadLb: kg.toPounds(60), reps: 5, rpe: 8, unit: kg) == "60 × 5 @ 8")
        #expect(HouseText.delta(kg.toPounds(-2.5), unit: kg) == "\u{2212}2.5")
    }

    @Test("sets read load × reps @ RPE")
    func sets() {
        #expect(HouseText.set(loadLb: 315, reps: 5, rpe: 8) == "315 × 5 @ 8")
        #expect(HouseText.set(loadLb: nil, reps: 12, rpe: nil) == "× 12")
        #expect(HouseText.day("2026-11-23") == "23 Nov")
    }
}
