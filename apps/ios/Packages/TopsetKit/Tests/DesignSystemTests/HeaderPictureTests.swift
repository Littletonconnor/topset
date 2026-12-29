import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("What stands at the top of a page")
struct HeaderPictureTests {
    private let pictures: [HeaderPicture] = [
        .lifts((0..<5).map { .init("lift-\($0)", sets: 4) }), .bar([WeightPlate(45, metric: false)]),
        .loaded("deadlift", [WeightPlate(45, metric: false)]), .lifter("deadlift"), .land,
        .rack([.init(id: "a", name: "December", bells: [true, false], color: .blue)]),
        .pins([.init(id: "a", name: "Back Squat", weight: "255", share: 0.5, added: 0)]),
    ]

    @Test("the plate in the sky is behind the picture, on the page and over the ground")
    func plate() {
        for (picture, room) in pictures.flatMap({ picture in
            [StandRoom.header, .beside, .step(760)].map { (picture, $0) }
        }) {
            let height = picture.height(width: 393, in: room)
            let plate = picture.plate(in: CGRect(x: 0, y: 100, width: 393, height: height), room: room)
            #expect(height > picture.foot)
            #expect((0...393).contains(plate.middle.x))
            #expect(plate.middle.y < 100 + height)
            #expect(plate.radius > 0)
        }
    }

    @Test("a picture has more room on a page of its own")
    func rooms() {
        let lifter = HeaderPicture.lifter("deadlift")
        #expect(lifter.height(width: 393, in: .step(760)) > lifter.height(width: 393))
    }
}
