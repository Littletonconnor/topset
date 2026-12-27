import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("Stacks of new bests")
struct BestStacksTests {
    @Test("the tallest stack leaves room for the face on it, however many there are", arguments: [1, 9, 40, 200])
    func tall(most: Int) {
        let shape = BestStacksShape(size: CGSize(width: 402, height: 320), stacks: 4, most: most)
        #expect(shape.faceHeight(over: most) - shape.face / 2 >= 0)
        #expect(shape.plate(0, place: 0).maxY <= shape.ground)
    }

    @Test("eight people stand side by side inside the picture", arguments: [CGFloat(320), 402])
    func many(width: CGFloat) {
        let shape = BestStacksShape(size: CGSize(width: width, height: 320), stacks: 8, most: 9)
        #expect(shape.plate(0, place: 0).minX >= 16)
        #expect(shape.plate(7, place: 0).maxX <= width - 16)
        #expect(shape.plate(0, place: 0).maxX < shape.plate(1, place: 0).minX)
    }

    @Test("with nobody's yet there is still a pin each")
    func none() {
        let shape = BestStacksShape(size: CGSize(width: 402, height: 320), stacks: 2, most: 0)
        #expect(shape.top(over: 0) < shape.ground)
    }
}
