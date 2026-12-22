import Testing

@testable import Training

@Suite("Run split bar")
struct RunSplitBarTests {
    @Test("the fastest whole split is full, slower ones shorter, a short last one by its distance")
    func shares() {
        let mile = RunUnit.mi.metres
        let bars = RunSplitBar.bars(
            [
                RunSplit(metres: mile, seconds: 600), RunSplit(metres: mile * 0.995, seconds: 480),
                RunSplit(metres: mile / 2, seconds: 200),
            ], unit: .mi)
        #expect(bars.map(\.share) == [0.8, 1, 0.5])
        #expect(bars.map(\.isFastest) == [false, true, false])
    }

    @Test("a run shorter than a mile has no fastest split")
    func short() {
        let bars = RunSplitBar.bars([RunSplit(metres: 400, seconds: 120)], unit: .km)
        #expect(bars == [RunSplitBar(share: 0.4, isFastest: false)])
    }
}
