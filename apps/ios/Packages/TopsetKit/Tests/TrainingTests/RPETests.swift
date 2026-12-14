import Testing

@testable import Training

@Suite("RPE")
struct RPETests {
    @Test("the scale is whole numbers from 6 to 10")
    func scale() {
        #expect(RPE.values == [6, 7, 8, 9, 10])
        #expect(!RPE.isValid(8.5))
    }

    @Test("an old half step rounds up onto the scale")
    func whole() {
        #expect(RPE.whole(8.5) == 9)
        #expect(RPE.whole(7) == 7)
        #expect(RPE.whole(5) == nil)
        #expect(RPE.whole(10.5) == nil)
    }

    @Test("RPE 8 means two reps were left")
    func reserve() {
        #expect(RPE.repsInReserve(8) == 2)
        #expect(RPE.reserveLabel(8) == "2 left")
        #expect(RPE.reserveLabel(10) == "Max")
    }

}
