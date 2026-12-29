import CoreGraphics
import Testing

@testable import History

@Suite("Where a run's flags stand")
struct CardioSkyPlotTests {
    @Test("flags stay on the screen and clear of the lifter", arguments: [1, 2, 7, 8, 26, 50])
    func fits(count: Int) throws {
        for width in [320, 402, 700] as [CGFloat] {
            let plot = CardioSkyPlot(count: count, width: width)
            let last = try #require(plot.poles.last)
            #expect(plot.poles.count == count)
            #expect(plot.poles.first == CardioSkyPlot.leading)
            #expect(last + plot.flagWidth <= plot.lifter - 40)
            #expect(plot.pitch <= CardioSkyPlot.widestPitch)
        }
    }
}
