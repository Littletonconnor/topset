import CoreGraphics
import Testing

@testable import History

@Suite("Where cardio's bars stand")
struct CardioSkyPlotTests {
    @Test("bars stay on the screen and clear of the lifter", arguments: [1, 2, 7, 8, 26, 50])
    func fits(count: Int) throws {
        for width in [320, 402, 700] as [CGFloat] {
            let plot = CardioSkyPlot(count: count, width: width)
            let first = try #require(plot.middles.first)
            let last = try #require(plot.middles.last)
            #expect(plot.middles.count == count)
            #expect(first - plot.barWidth / 2 >= CardioSkyPlot.leading)
            #expect(last + plot.barWidth / 2 <= plot.lifter - 40)
            #expect(plot.pitch <= CardioSkyPlot.widestPitch)
        }
    }

    @Test("with no bars the lifter stands more in the middle")
    func alone() {
        #expect(CardioSkyPlot(count: 0, width: 402).lifter < CardioSkyPlot(count: 8, width: 402).lifter)
    }
}
