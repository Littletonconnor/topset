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
        #expect(layout.middle + layout.half + layout.collar + loaded + layout.sleeve <= 377)
    }

    @Test("one bar across a card stays in it, whatever it is loaded with", arguments: [88, 130])
    func strip(height: CGFloat) {
        let heavy = bars([45, 45, 45, 45, 45, 45, 25, 10, 5])[0]
        let pair = RackBar(name: "", weight: nil, load: .dumbbells(size: 1))
        for bar in [heavy, pair] {
            let layout = RackLayout(strip: CGSize(width: 343, height: height), bar: bar)
            let loaded = bar.edges.reduce(0) { $0 + $1.width * layout.squeeze + RackLayout.gap }
            let reach = max(layout.half * 0.62 + 25, layout.half + layout.collar + loaded + layout.sleeve)
            #expect(layout.middle + reach <= 343)
            #expect(layout.middle - reach >= 343 - RackLayout.stripWidth)
            #expect(layout.crown < 0 && layout.height(of: 0) < layout.ground)
        }
    }

    @Test("the plate in the sky is right behind the lifter's own bar")
    func sun() {
        let layout = RackLayout(size: CGSize(width: 393, height: 560), top: 150, bars: bars([45]))
        #expect(abs(layout.sun(at: 2).midY - layout.height(of: 2)) < 0.01)
    }
}
