import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Where the strength rack stands")
struct RackLayoutTests {
    private func bars(_ plates: [Double]) -> [RackBar] {
        (0..<5).map { _ in
            RackBar(name: "", weight: nil, load: .plates(plates.map { WeightPlate($0, metric: false) }))
        }
    }

    @Test("every bar is in the picture, clear of the words above", arguments: [360, 480, 620])
    func fits(height: CGFloat) {
        let layout = RackLayout(size: CGSize(width: 393, height: height), top: 150, bars: bars([45, 45]))
        #expect(layout.crown >= 150)
        #expect(layout.height(of: 0) < layout.ground)
        #expect(layout.height(of: 1) < layout.height(of: 0))
    }

    @Test("a very heavy bar stays on the screen: thinner plates on a narrow phone")
    func heavy() {
        let heavy = bars([45, 45, 45, 45, 45, 45, 25, 10, 5])
        let layout = RackLayout(size: CGSize(width: 375, height: 500), top: 150, bars: heavy)
        let loaded = heavy[4].edges.reduce(0) { $0 + $1.width * layout.squeeze + RackLayout.gap }
        #expect(layout.middle + layout.half + RackLayout.collar + loaded + RackLayout.sleeve <= 377)
    }

    @Test("the plate in the sky is right behind the lifter's own bar")
    func sun() {
        let layout = RackLayout(size: CGSize(width: 393, height: 560), top: 150, bars: bars([45]))
        #expect(abs(layout.sun(at: 2).midY - layout.height(of: 2)) < 0.01)
    }
}
