import Testing
import Training

@testable import Store

@Suite("The nearest plates")
struct NearestPlatesTests {
    @Test("an estimated max is loaded with the nearest plates a gym has")
    func side() {
        #expect(NearestPlates.side(225, unit: .pounds) == [45, 45])
        #expect(NearestPlates.side(221.4, unit: .pounds) == [45, 35, 5, 2.5])
        #expect(NearestPlates.side(20, unit: .pounds).isEmpty)
    }

    @Test("the plates to go make up the difference on each side")
    func toGo() {
        #expect(NearestPlates.toGo(from: 455, to: 495, unit: .pounds) == [10, 10])
        #expect(NearestPlates.toGo(from: 495, to: 455, unit: .pounds).isEmpty)
        let kilograms = NearestPlates.toGo(
            from: WeightUnit.kilograms.toPounds(100), to: WeightUnit.kilograms.toPounds(140), unit: .kilograms)
        #expect(kilograms == [20])
    }
}
