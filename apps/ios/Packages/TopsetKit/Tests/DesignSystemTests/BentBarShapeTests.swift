import CoreGraphics
import Foundation
import Testing

@testable import DesignSystem

@Suite("The bar a new best was lifted on")
struct BentBarShapeTests {
    private let size = CGSize(width: 370, height: 154)

    private func bar(_ pairs: Int) -> BentBarShape {
        BentBarShape(size: size, plates: Array(repeating: (radius: 225, thickness: 38), count: pairs))
    }

    @Test("more plates bend it further, and an empty bar is straight")
    func bend() {
        #expect(bar(0).sag == 0)
        #expect(bar(1).sag < bar(2).sag)
        #expect(bar(2).sag < bar(4).sag)
        #expect(bar(2).dip(at: BentBarShape.hooks, bend: 1) == 0)
    }

    @Test("however many plates are on, they stay on the bar", arguments: 1...8)
    func fits(pairs: Int) {
        let shape = bar(pairs)
        #expect(shape.clip <= BentBarShape.half)
        for (inner, outer) in zip(shape.plates, shape.plates.dropFirst()) {
            #expect(inner.out + inner.width / 2 <= outer.out - outer.width / 2)
        }
    }
}
