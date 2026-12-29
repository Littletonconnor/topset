import SwiftUI
import Testing

@testable import DesignSystem

@Suite("Plates along the ground")
struct PlateRowShapeTests {
    @Test("every plate a gym can have fits, side by side", arguments: [320.0, 393, 440])
    func fits(width: Double) {
        let plates = [25, 20, 15, 10, 5, 2.5, 1.25].map { WeightPlate($0, metric: true) }
        let places = PlateRowShape(width: width, plates: plates).places
        #expect(places.count == 7)
        #expect(places.allSatisfy { $0.x - $0.radius >= 0 && $0.x + $0.radius <= width })
        #expect(zip(places, places.dropFirst()).allSatisfy { $0.x + $0.radius < $1.x - $1.radius })
        #expect(PlateRowShape(width: width, plates: []).places.isEmpty)
    }
}
