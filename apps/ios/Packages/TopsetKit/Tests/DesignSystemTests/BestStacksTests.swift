import CoreGraphics
import Testing

@testable import DesignSystem

@Suite("Stacks of new bests")
struct BestStacksTests {
    @Test("the tallest stack leaves room for the face on it, however many there are", arguments: [1, 9, 40, 200])
    func tall(most: Int) {
        let shape = BestStacksShape(size: CGSize(width: 402, height: 320), stacks: 4, most: most)
        #expect(shape.faceHeight(over: Double(shape.plates(most))) - shape.face / 2 >= 0)
        #expect(shape.plate(0, place: 0).maxY <= shape.ground)
    }

    @Test("eight people stand side by side inside the picture", arguments: [CGFloat(320), 402])
    func many(width: CGFloat) {
        let shape = BestStacksShape(size: CGSize(width: width, height: 320), stacks: 8, most: 9)
        #expect(shape.plate(0, place: 0).minX >= 16)
        #expect(shape.plate(7, place: 0).maxX <= width - 16)
        #expect(shape.plate(0, place: 0).maxX < shape.plate(1, place: 0).minX)
    }

    @Test("draws a plate each up to ten, then a share of the tallest, with nobody behind level with the leader")
    func plates() {
        let few = BestStacksShape(size: CGSize(width: 402, height: 300), stacks: 3, most: 10)
        #expect([10, 4, 0].map(few.plates) == [10, 4, 0])
        let many = BestStacksShape(size: CGSize(width: 402, height: 300), stacks: 5, most: 30)
        #expect([30, 29, 13, 1, 0].map(many.plates) == [10, 9, 4, 1, 0])
    }

    @Test("with nobody's yet there is still a pin each")
    func none() {
        let shape = BestStacksShape(size: CGSize(width: 402, height: 320), stacks: 2, most: 0)
        #expect(shape.top(over: 0) < shape.ground)
    }

    @Test("the plate stands on the ground behind the tallest stack", arguments: [0, 3, 40])
    func plate(most: Int) {
        let picture = CGSize(width: 402, height: BestStack.height(most: most) + 220)
        let sun = Landscape.Stage.stacks(most: most).plate(in: picture)
        #expect(sun.maxY <= picture.height - BestStack.foot + 0.01)
        #expect(sun.minY >= 220)
        #expect(sun.midX == 201)
    }
}
