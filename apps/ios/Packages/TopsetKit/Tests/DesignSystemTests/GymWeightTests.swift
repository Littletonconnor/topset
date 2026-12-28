import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Weights that aren't a barbell")
struct GymWeightTests {
    @Test("there is a picture for each")
    func pictures() {
        for name in ["dumbbell", "kettlebell", "ball", "stack-rest", "stack-up", "stack-pin"] {
            #expect(GymWeight.hasPicture(name), "gear-\(name)")
        }
    }

    @Test("a heavier weight puts the pin lower, with some of the stack always left")
    func pin() {
        let rows = [0, 0.1, 0.3, 0.6, 0.9, 1, 3].map(StackLayout.row)
        #expect(rows == rows.sorted())
        #expect(rows.first == 0)
        #expect(rows.last == StackLayout.rows - 2)
    }

    @Test("the front of a plate is nearer the lifter than its back, so lower in the picture")
    func points() {
        #expect(StackLayout.point(0, 0, 0) == StackLayout.origin)
        #expect(StackLayout.point(0, 0, 55).y > StackLayout.origin.y)
        #expect(StackLayout.point(0, -29, 0).y > StackLayout.point(0, 0, 0).y)
    }
}
