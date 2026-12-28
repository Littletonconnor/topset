import Foundation
import Testing

@testable import DesignSystem

@MainActor
@Suite("Marks on the plate in the sky")
struct PlateNotchesTests {
    @Test("they go from left to right over the top, the same on both sides", arguments: [1, 20, 45])
    func angles(count: Int) {
        let angles = (0..<count).map { PlateNotches.angle($0, of: count) }
        #expect(angles == angles.sorted())
        #expect(abs((angles.first ?? 0) + (angles.last ?? 0)) < 0.0001)
        // The last is still over the plate's middle, where no mountain reaches.
        #expect(cos(angles.last ?? 0) > 0)
    }
}
