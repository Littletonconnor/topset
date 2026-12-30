import CoreGraphics
import SwiftUI
import Testing

@testable import DesignSystem

@Suite("Where a sky's picture stands")
struct GeometryProxySettledTests {
    @Test("a page that has moved a billionth of a point is where it was, so its sky isn't drawn again")
    func still() {
        let rect = CGRect(x: 20, y: 211.333_333_333_3, width: 353, height: 132.5)
        let slid = CGRect(x: 20.000_000_000_1, y: 211.333_333_299_9, width: 353, height: 132.499_999_999)
        #expect(GeometryProxy.settled(rect) == GeometryProxy.settled(slid))
    }

    @Test("halves and thirds of a point stay on their pixels", arguments: [0, 0.5, 1.0 / 3, 2.0 / 3])
    func pixels(part: Double) {
        let rect = CGRect(x: 100 + part, y: 200 + part, width: 300, height: 90 + part)
        let near = GeometryProxy.settled(rect)
        #expect(abs(near.minX - rect.minX) < 0.000_001)
        #expect(abs(near.minY - rect.minY) < 0.000_001)
        #expect(abs(near.height - rect.height) < 0.000_001)
    }
}
