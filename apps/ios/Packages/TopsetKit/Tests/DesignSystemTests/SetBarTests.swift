import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Sets on the end of a bar")
struct SetBarTests {
    @Test("every plate is on the sleeve and clear of the ground", arguments: [1, 10, 26, 40], [320.0, 393, 700])
    func inside(count: Int, width: Double) {
        let shape = SetBarShape(size: CGSize(width: width, height: SetBarShape.height), count: count)
        #expect(shape.plate(0).minX >= shape.collar.maxX)
        #expect(shape.plate(count - 1).maxX <= shape.sleeve.maxX)
        #expect(shape.plate(0).minY >= 0 && shape.plate(0).maxY <= SetBarShape.height)
        for place in 1..<max(count, 2) where place < count {
            #expect(shape.plate(place).minX > shape.plate(place - 1).maxX)
        }
    }
}
