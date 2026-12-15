import Testing

@testable import Training

@Suite("Weight units")
struct WeightUnitTests {
    @Test("a load typed in either unit reads back exactly as typed")
    func roundTrip() throws {
        for unit in WeightUnit.allCases {
            for quarter in 0...2000 {
                let typed = Double(quarter) / 4
                let pounds = try #require(typedLoad(decimalText(typed), unit: unit))
                #expect(loadText(pounds, unit: unit) == decimalText(typed))
            }
        }
    }

    @Test("pounds read as pounds; kilograms convert by the exact definition")
    func text() {
        #expect(loadLabel(185, unit: .pounds) == "185 lb")
        #expect(loadLabel(220.462_262_185, unit: .kilograms) == "100 kg")
        #expect(loadLabel(226.3, unit: .kilograms) == "102.65 kg")
        #expect(loadText(250.3, unit: .kilograms, whole: true) == "114")
        #expect(WeightUnit.kilograms.toPounds(1) == 1 / 0.453_592_37)
    }

    @Test("history entered in pounds reads like plates in kilograms")
    func poundHistoryInKilograms() {
        #expect(loadText(215, unit: .kilograms) == "97.5")
        #expect(loadText(182.5, unit: .kilograms) == "83")
        #expect(loadText(226, unit: .kilograms) == "102.5")
        #expect(loadText(215, unit: .pounds) == "215")
    }

    @Test("typing accepts a comma as the decimal mark and refuses words")
    func typing() {
        #expect(typedLoad("102,5", unit: .pounds) == 102.5)
        #expect(typedLoad("heavy", unit: .pounds) == nil)
        #expect(typedLoad("", unit: .kilograms) == nil)
    }

    @Test("kilogram equipment reads as round kilograms")
    func equipment() {
        let gym = WeightUnit.kilograms.standardGym
        #expect(loadText(gym.barLb, unit: .kilograms) == "20")
        #expect(
            WeightUnit.kilograms.plates.map { loadText($0, unit: .kilograms) } == [
                "25", "20", "15", "10", "5", "2.5", "1.25",
            ])
        #expect(WeightUnit.pounds.standardGym == GymInput.standard)
    }

    @Test("switching picks the nearest usual size in the new unit")
    func nearest() {
        let kilograms = WeightUnit.kilograms
        #expect(loadText(kilograms.nearest(45, in: kilograms.bars), unit: .kilograms) == "20")
        #expect(loadText(kilograms.nearest(35, in: kilograms.plates), unit: .kilograms) == "15")
        #expect(WeightUnit.pounds.nearest(kilograms.toPounds(20), in: WeightUnit.pounds.bars) == 45)
    }

    @Test("the setting starts in pounds")
    func setting() {
        #expect(WeightUnitSetting().unit == .pounds)
    }
}
