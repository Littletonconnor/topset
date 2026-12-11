import Testing

@testable import Training

@Suite("Plate math")
struct PlateMathTests {
    @Test("185 lb is a 45 and a 25 on each side")
    func standardLoad() {
        #expect(PlateMath.perSide(loadLb: 185) == [45, 25])
        #expect(PlateMath.hint(loadLb: 185) == "Each side of a 45 lb bar: 45 + 25")
    }

    @Test("the bar alone says so")
    func justTheBar() {
        #expect(PlateMath.hint(loadLb: 45) == "Just the 45 lb bar")
    }

    @Test("a load the plates can't make has no hint")
    func impossible() {
        #expect(PlateMath.perSide(loadLb: 46) == nil)
        #expect(PlateMath.perSide(loadLb: 40) == nil)
    }

    @Test("finds the fewest plates even when largest-first would fail")
    func fewestPlates() {
        let gym = GymInput(barLb: 45, platesLb: [45, 35], dumbbells: GymInput.standard.dumbbells, machineStepLb: 5)
        #expect(PlateMath.perSide(loadLb: 185, gym: gym) == [35, 35])
    }

    @Test("microplates keep quarter pounds exact")
    func microplates() {
        var gym = GymInput.standard
        gym.platesLb.append(1.25)
        #expect(PlateMath.perSide(loadLb: 137.5, gym: gym) == [45, 1.25])
    }
}
