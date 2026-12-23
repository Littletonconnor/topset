import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Small bar")
struct BarGlyphTests {
    @Test("a full sleeve stays on the bar, and plates never overlap")
    func fits() {
        for metric in [false, true] {
            let plates = WeightPlate.fitting(
                Array(repeating: metric ? 25 : 45, count: 9).map { WeightPlate($0, metric: metric) })
            let frames = BarGlyph.frames(plates, height: BarGlyph.size.height)
            #expect(frames.count == 9)
            #expect((frames.last?.maxX ?? 99) <= BarGlyph.size.width)
            #expect(zip(frames, frames.dropFirst()).allSatisfy { $0.maxX <= $1.minX })
        }
    }

    @Test("a heavier plate is taller")
    func heights() {
        let plates = [45, 25, 10, 5].map { WeightPlate($0, metric: false) }
        let heights = BarGlyph.frames(plates, height: 20).map(\.height)
        #expect(heights == heights.sorted(by: >))
        #expect(heights.first == 20)
    }
}
