import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Two people passing a ball")
struct BallPassShapeTests {
    /// The invite sheet's shortest, a card's, a tall one and a narrow one.
    private let shapes = [(358, 90), (358, 150), (358, 190), (240, 170)].map {
        BallPassShape(size: CGSize(width: $0.0, height: $0.1))
    }

    @Test("both pins and both people stay in the picture")
    func fits() {
        for shape in shapes {
            for side in PartnerSide.allCases {
                let head = shape.head(side)
                let round = PinOutline.radius(face: shape.faceSize)
                #expect(head.x - round > 0 && head.x + round < shape.size.width)
                #expect(head.y - PinOutline.height(face: shape.faceSize) > 0)
                #expect(abs(shape.across(side) - shape.size.width / 2) + 58 * shape.unit < shape.size.width / 2)
            }
            #expect(shape.ground < shape.size.height)
        }
    }

    @Test("over a button they stand clear of a card's words above and its button below, however tall it grows")
    func overButton() {
        for height in [252.0, 300] {
            for width in [290.0, 370] {
                let shape = BallPassShape(size: CGSize(width: width, height: height), isOverButton: true)
                let pins = shape.head(.friend).y - PinOutline.height(face: shape.faceSize)
                // The words end 160 points above the card's foot, and the button is 36 tall, 14 up.
                #expect(pins >= height - SetupScene.foot - 25)
                #expect(shape.ground <= height - 50)
            }
        }
    }

    @Test("on a card as wide as the screen the pins still stand clear of its words")
    func wideCard() {
        for width in [290.0, 338, 398] {
            let shape = BallPassShape(size: CGSize(width: width, height: SetupScene.height))
            let pins = shape.head(.me).y - PinOutline.height(face: shape.faceSize)
            // Its words are a title and a line, and end 62 points down.
            #expect(pins >= 70)
        }
    }

    @Test("the pin for whoever is next stands clear of the ball in the lifter's hands")
    func open() {
        for shape in shapes {
            let ball = shape.ball(thrown: 0).x + BallPassShape.ball / 2 * shape.unit
            #expect(shape.spot.x - PinOutline.radius(face: shape.openFaceSize) > ball)
        }
    }

    @Test("the ball leaves the lifter's hands, rises and heads for the friend")
    func thrown() {
        for shape in shapes {
            let (held, flying) = (shape.ball(thrown: 0), shape.ball(thrown: 1))
            #expect(held.x > shape.across(.me) && held.x < shape.size.width / 2)
            #expect(flying.x > shape.size.width / 2 && flying.x < shape.across(.friend))
            #expect(flying.y < held.y)
        }
    }

    @Test("the ball flies clear of the plate's middle, on a picture no wider than it needs")
    func clear() {
        for shape in shapes where shape.unit == shape.size.height / 170 {
            let hub = shape.plate.midY - shape.plate.height / 2 * 0.31
            #expect(shape.ball(thrown: 1).y + 11.5 * shape.unit < hub)
        }
    }
}
