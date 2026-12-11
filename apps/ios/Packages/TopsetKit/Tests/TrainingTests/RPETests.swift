import Testing

@testable import Training

@Suite("RPE")
struct RPETests {
    @Test("the scale is 6, then half steps from 7 to 10")
    func scale() {
        #expect(RPE.values == [6, 7, 7.5, 8, 8.5, 9, 9.5, 10])
        #expect(!RPE.isValid(6.5))
    }

    @Test("RPE 8 means two reps were left")
    func reserve() {
        #expect(RPE.repsInReserve(8) == 2)
        #expect(RPE.reserveLabel(8) == "2 left")
        #expect(RPE.reserveLabel(10) == "Max")
    }
}
