import Testing
import Training

@testable import Store

@Suite("Lighter sets in real weights")
struct LighterWeightsTests {
    private let bench = LighterWeights(
        topLb: 200, exerciseID: "barbell-bench-press", gym: WeightUnit.pounds.standardGym)

    @Test("back-offs and drops read as what goes on the bar")
    func weights() {
        #expect(bench.backOff(10) == "180 lb")
        #expect(bench.drops(20, count: 1) == "160 lb")
        #expect(bench.drops(20, count: 2) == "160 → 125 lb")
        #expect(bench.drops(20, count: 0) == nil)
    }

    @Test("a lift with no weight yet has none to name")
    func none() {
        let unknown = LighterWeights(topLb: nil, exerciseID: "barbell-bench-press")
        #expect(!unknown.isKnown)
        #expect(unknown.backOff(10) == nil)
        #expect(unknown.drops(20, count: 2) == nil)
        #expect(LighterWeights.share(10) == "10% lighter")
    }

    @Test("two shares that make the same weight are offered once, keeping the one picked")
    func offered() {
        let light = LighterWeights(topLb: 20, exerciseID: "x", gym: WeightUnit.pounds.standardGym)
        let text = { light.backOff($0) ?? "" }
        let offered = LighterWeights.offered([5, 10, 15, 20], keeping: 10, text: text)
        #expect(offered.contains(10))
        #expect(Set(offered.map(text)).count == offered.count)
        #expect(LighterWeights.offered([5, 10, 15], keeping: 12) { "\($0)" } == [5, 10, 12, 15])
    }
}
