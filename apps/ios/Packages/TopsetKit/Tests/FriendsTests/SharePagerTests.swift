import CoreGraphics
import Testing

@testable import Friends

@MainActor
@Suite("Share pictures side by side")
struct SharePagerTests {
    @Test("a short picture shows nearly full size; a tall one shrinks until Send stays on the screen with it")
    func scale() {
        #expect(SharePager.scale(366) == 0.9)
        #expect(SharePager.scale(744) * 744 == SharePager.tallest)
    }
}
