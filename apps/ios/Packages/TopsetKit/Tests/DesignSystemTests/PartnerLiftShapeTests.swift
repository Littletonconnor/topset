import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Two people under one bar")
struct PartnerLiftShapeTests {
    /// The invite sheet's, a card's, a tall one and a narrow one.
    private let sizes = [(358, 90), (358, 150), (358, 190), (240, 170)].map { CGSize(width: $0.0, height: $0.1) }

    private func shape(_ size: CGSize, isOpen: Bool = false, lift: Double = 1) -> PartnerLiftShape {
        PartnerLiftShape(size: size, isOpen: isOpen, lift: lift)
    }

    @Test("the bar is level once both hold it, and hangs on the open side until then")
    func hangs() {
        for size in sizes {
            #expect(shape(size).turn == 0)
            let open = shape(size, isOpen: true)
            #expect(open.bar(at: open.across(.friend)) > open.bar(at: open.across(.me)))
        }
    }

    @Test("both hands of each person are on the bar")
    func hands() {
        for size in sizes {
            let open = shape(size, isOpen: true, lift: 0.5)
            for side in PartnerSide.allCases {
                #expect(open.lifter(side).hands.allSatisfy { $0.y == open.bar(at: $0.x) })
            }
        }
    }

    @Test("the plates, the faces and the feet stay in the picture, all the way up")
    func fits() {
        for size in sizes {
            for isOpen in [true, false] {
                for lift in [0, 0.5, 1] {
                    let shape = shape(size, isOpen: isOpen, lift: lift)
                    let end = size.width / 2 - shape.plates
                    #expect(end - 19 * shape.unit > 0)
                    #expect(shape.bar(at: end) - 18 * shape.unit > 0)
                    for side in PartnerSide.allCases {
                        let lifter = shape.lifter(side)
                        #expect(lifter.face.y < lifter.shoulder && lifter.shoulder < lifter.hip)
                        #expect(lifter.hip < shape.ground && shape.ground < size.height)
                    }
                }
            }
        }
    }

    @Test("pressing lifts the bar and brings the knees in")
    func presses() {
        for size in sizes {
            let (low, high) = (shape(size, lift: 0), shape(size, lift: 1))
            #expect(high.bar(at: high.across(.me)) < low.bar(at: low.across(.me)))
            #expect(high.lifter(.me).knee < low.lifter(.me).knee)
        }
    }
}
