import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A month of plates")
struct MonthPlatesTests {
    @Test("a month's days sit under their weekdays, inside the picture")
    func month() {
        let size = CGSize(width: 150, height: 128)
        let spots = MonthPlates.spots(leading: 6, days: 31, in: size)
        #expect(spots.count == 31)
        // The 1st is a Sunday, so the 2nd starts the next row.
        #expect(spots[1].minX < spots[0].minX && spots[1].minY > spots[0].minY)
        #expect(spots.allSatisfy { CGRect(origin: .zero, size: size).contains($0) })
    }

    @Test(
        "a month sits in the middle of its picture, however many weeks it has", arguments: [(0, 28), (1, 31), (6, 31)])
    func middle(leading: Int, days: Int) throws {
        let spots = MonthPlates.spots(leading: leading, days: days, in: CGSize(width: 150, height: 128))
        let (first, last) = (try #require(spots.first), try #require(spots.last))
        #expect(abs(first.minY - (128 - last.maxY)) < 0.01)
    }
}
