import Testing
import Training

@testable import Programs

@MainActor
@Suite("Changing a muscle's sets")
struct MuscleSetsSheetTests {
    private let band = Bounds(min: 10, max: 20)

    @Test("inside the range: now, and steps that stay inside it")
    func inRange() {
        #expect(MuscleSetsSheet.options(now: 14, band: band) == [10, 12, 14, 16, 18])
        #expect(MuscleSetsSheet.options(now: 19, band: band) == [15, 17, 19])
    }

    @Test("off the range: now, and steps toward it, however far it is")
    func offRange() {
        #expect(MuscleSetsSheet.options(now: 4, band: band) == [4, 6, 8])
        #expect(MuscleSetsSheet.options(now: 26, band: band) == [22, 24, 26])
    }

    @Test("the range says what most people do best on, with no floor for a muscle other lifts train")
    func range() {
        #expect(MuscleSetsSheet.range(Bounds(min: 10, max: 20)) == "Most people do best on 10 to 20.")
        #expect(MuscleSetsSheet.range(Bounds(min: 0, max: 20)) == "Most people do best on up to 20.")
    }
}
