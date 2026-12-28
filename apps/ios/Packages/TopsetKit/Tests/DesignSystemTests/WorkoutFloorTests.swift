import CoreGraphics
import Foundation
import Testing

@testable import DesignSystem

@MainActor
@Suite("A workout's lifts on one floor")
struct WorkoutFloorTests {
    @Test("every lift's sets are under it and clear of the next lift's", arguments: 1...6)
    func sets(count: Int) {
        let shape = WorkoutFloorShape(size: CGSize(width: 370, height: 150), count: count)
        var last: CGFloat = 0
        for lift in 0..<count {
            let plates = shape.sets(6, on: lift)
            #expect(plates.count == 6)
            for plate in plates {
                #expect(plate.width > 0)
                #expect(plate.minX > last)
                last = plate.maxX
            }
        }
        #expect(last < 370)
    }
}
