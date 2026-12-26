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
}
