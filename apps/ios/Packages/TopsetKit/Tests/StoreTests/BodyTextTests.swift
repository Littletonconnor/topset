import Contracts
import Testing
import Training

@testable import Store

@Suite("Body text")
struct BodyTextTests {
    @Test("weight in the lifter's unit, lengths in inches or centimetres")
    func units() {
        #expect(BodyText.text(.bodyweightLb, 182.4, unit: .pounds) == "182.4 lb")
        #expect(BodyText.text(.waistIn, 33.5, unit: .pounds) == "33.5 in")
        #expect(BodyText.text(.waistIn, 33.5, unit: .kilograms) == "85.1 cm")
        #expect(BodyText.text(.bodyFatPct, 16, unit: .kilograms) == "16%")
    }

    @Test("a typed number is read back in pounds and inches")
    func typed() throws {
        #expect(BodyText.typed(.bodyweightLb, "182.4", unit: .pounds) == 182.4)
        let inches = try #require(BodyText.typed(.waistIn, "85.1", unit: .kilograms))
        #expect(abs(inches - 33.5) < 0.01)
        #expect(BodyText.typed(.waistIn, "", unit: .pounds) == nil)
    }

    @Test("a value already in the lifter's unit reads as the screen writes it")
    func spoken() {
        #expect(BodyText.spoken(.bodyweightLb, shown: 82.66, unit: .kilograms) == "82.7 kg")
        #expect(BodyText.spoken(.bodyFatPct, shown: 16, unit: .pounds) == "16%")
    }
}
