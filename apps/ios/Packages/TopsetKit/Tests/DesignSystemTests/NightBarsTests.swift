import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Two weeks of nights")
struct NightBarsTests {
    private func shape(_ nights: [Double?], usual: Double?) -> NightBarsShape {
        NightBarsShape(size: CGSize(width: 361, height: NightBars.height), nights: nights, usual: usual, sky: 48)
    }

    @Test("bars stand on the ground under a clear sky, side by side")
    func inside() throws {
        let shape = shape([350, 420, 500], usual: 420)
        let bars = try (0..<3).map { try #require(shape.bar($0)) }
        for bar in bars { #expect(bar.minY >= 47 && bar.minX >= 16 && bar.maxX <= 345) }
        #expect(bars[0].maxX < bars[1].minX && bars[1].maxX < bars[2].minX)
        #expect(bars[0].minY > bars[1].minY && bars[1].minY > bars[2].minY)
    }

    @Test("one line stands at the usual, over a short night's bar and under a long one's top")
    func usual() throws {
        let shape = shape([350, 420, nil, 480], usual: 420)
        let line = try #require(shape.usualLine)
        #expect(try line < #require(shape.bar(0)).minY && line > #require(shape.bar(3)).minY)
        #expect(try abs(line - #require(shape.bar(1)).minY) < 0.01)
        #expect(shape.bar(2) == nil)
    }

    @Test("no line without a usual, or before the first night")
    func noLine() {
        #expect(shape([350], usual: nil).usualLine == nil)
        #expect(shape([nil, nil], usual: 420).usualLine == nil)
    }
}
