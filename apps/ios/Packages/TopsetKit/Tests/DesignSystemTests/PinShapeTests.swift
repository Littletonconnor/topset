import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A week as loading pins")
struct PinShapeTests {
    @Test(
        "every plate stays between the words and the ground, on its own pin",
        arguments: [1, 2, 3, 4], [1, 3, 4, 7])
    func inside(pins: Int, places: Int) {
        let screen = PinShape(
            size: CGSize(width: 402, height: 874), pins: pins, places: places, top: 200, covered: 90, people: 110)
        let card = PinShape(size: CGSize(width: 370, height: 300), pins: pins, places: places, top: 16, people: 76)
        for shape in [screen, card] {
            #expect(shape.tip >= shape.top)
            for pin in 0..<pins {
                let (foot, head) = (shape.plate(pin: pin, place: 0), shape.plate(pin: pin, place: places - 1))
                #expect(foot.maxY < shape.ground && head.minY > shape.tip)
                #expect(foot.minX >= 0 && foot.maxX <= shape.size.width)
                if pin > 0 { #expect(shape.plate(pin: pin - 1, place: 0).maxX < foot.minX) }
            }
        }
    }

    @Test("up to four workouts for two people are big enough to tap, and three people's names take two lines")
    func names() {
        let shape = PinShape(
            size: CGSize(width: 402, height: 874), pins: 2, places: 4, top: 200, covered: 90, people: 110)
        #expect(shape.plate.height >= 44 && !shape.isNarrow)
        #expect(
            PinShape(size: CGSize(width: 402, height: 874), pins: 3, places: 4, top: 200, covered: 90, people: 110)
                .isNarrow)
    }
}
