import Testing

@testable import DesignSystem

@MainActor
@Suite("Loading the bar")
struct WeightBarTests {
    private func plates(_ weights: [Double]) -> [WeightPlate] { weights.map { WeightPlate($0, metric: false) } }

    @Test("only plates past the ones already on slide down the sleeve")
    func added() {
        #expect(WeightBar.added(from: plates([45]), to: plates([45, 25])) == 1)
        #expect(WeightBar.added(from: plates([45, 25]), to: plates([45, 45])) == 1)
        #expect(WeightBar.added(from: plates([45, 45]), to: plates([45])) == 0)
        #expect(WeightBar.added(from: [], to: plates([35, 10, 5])) == 3)
        #expect(WeightBar.added(from: plates([45, 5]), to: plates([45, 5])) == 0)
    }
}
