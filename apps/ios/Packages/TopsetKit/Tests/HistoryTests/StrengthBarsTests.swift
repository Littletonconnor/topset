import DesignSystem
import Testing
import Training

@testable import History

@MainActor
@Suite("The strength rack's bars")
struct StrengthBarsTests {
    private let lifter = LiftLevel.Lifter(scale: .men, bodyweightLb: 180, age: 31)

    @Test("the plates on each side are the real ones for the weight, heaviest first")
    func plates() {
        func side(_ pounds: Double) -> [WeightPlate] { StrengthBars.plates(pounds, unit: .pounds) }
        #expect(side(225) == [WeightPlate(45, metric: false), WeightPlate(45, metric: false)])
        // 221.4 loads the nearest bar a gym can make, 220.
        #expect(side(221.4) == [45, 35, 5, 2.5].map { WeightPlate($0, metric: false) })
        #expect(side(45).isEmpty && side(20).isEmpty)
        let kilograms = StrengthBars.plates(WeightUnit.kilograms.toPounds(102.5), unit: .kilograms)
        #expect(kilograms == [25, 15, 1.25].map { WeightPlate($0, metric: true) })
    }

    @Test("five bars from Beginner up, with the lifter's own weights beside them")
    func bars() {
        let bars = StrengthBars.bars(for: "barbell-bench-press", lifter: lifter, unit: .pounds)
        #expect(bars.map(\.name) == ["Beginner", "Novice", "Intermediate", "Advanced", "Elite"])
        #expect(bars[2].weight == "221 lb")
    }

    @Test("until their details are known the bars are loaded with no weights beside them")
    func unknown() {
        let bars = StrengthBars.bars(for: "deadlift", lifter: nil)
        #expect(bars.count == 5 && bars.allSatisfy { $0.weight == nil })
    }

    @Test("a dumbbell lift has pairs of dumbbells, and its weights are for one hand")
    func dumbbells() {
        let bars = StrengthBars.bars(for: "dumbbell-bench-press", lifter: lifter, unit: .pounds)
        #expect(bars.last?.load == .dumbbells(size: 1))
        #expect(bars.first?.weight?.hasSuffix("a hand") == true)
    }

    @Test("a lift without levels has no rack")
    func none() {
        #expect(StrengthBars.bars(for: "leg-press", lifter: lifter).isEmpty)
    }
}
