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

    @Test("a warm-up asks reps left past 4, and the set keeps a rating on the scale")
    func warmUp() {
        #expect(RPE.warmUpAnswers.map(\.label) == ["0", "1", "2", "3", "4", "5+", "8+"])
        #expect(RPE.warmUpAnswers.map(\.rpe) == [10, 9, 8, 7, 6, 5, 2])
        #expect(RPE.warmUpStored(2) == 6)
        #expect(RPE.warmUpStored(8) == 8)
        #expect(RPE.warmUpSaid(2) == "8+")
        #expect(RPE.warmUpSaid(6.5) == nil)
    }
}
