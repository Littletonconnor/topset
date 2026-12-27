import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Days trained as a stack")
struct PlateStackTests {
    @Test("the tallest stack fits its height, a week's or a whole month's", arguments: [1, 5, 7, 31])
    func fits(most: Int) throws {
        let thickness = PlateStack.thickness(most: most, in: 72)
        let size = CGSize(width: 20, height: thickness * CGFloat(most) + 6)
        #expect(size.height <= 78)
        let plates = PlateStack.plates(most, thickness: thickness, in: size)
        #expect(plates.count == most)
        #expect(try #require(plates.last).minY >= 6)
        #expect(plates.allSatisfy { $0.height > 1 && $0.minX >= 0 && $0.maxX <= size.width })
    }

    @Test("a week off has a pin and no plate")
    func empty() {
        #expect(PlateStack.plates(0, thickness: 14, in: CGSize(width: 20, height: 6)).isEmpty)
    }
}
