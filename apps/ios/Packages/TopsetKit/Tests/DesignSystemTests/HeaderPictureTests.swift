import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("What stands at the top of a page")
struct HeaderPictureTests {
    private let pictures: [HeaderPicture] = [
        .lifts((0..<5).map { .init("lift-\($0)", sets: 4) }), .bar([WeightPlate(45, metric: false)]),
        .loaded("deadlift", [WeightPlate(45, metric: false)]), .lifter("deadlift"), .land, .emptyBar,
        .rack([.init(id: "a", name: "December", bells: [true, false], color: .blue)]),
        .pins([.init(id: "a", name: "Back Squat", weight: "255", share: 0.5, added: 0)]),
        .plates([.init(id: "1", label: "1", done: 4, spoken: "")]), .days(["back-squat", "deadlift"]),
        .sets(done: 6, toGo: 4), .nights([400, nil], usual: 420, first: "Dec 14", last: "Dec 27"),
        .weeks([.init(amount: 12, label: "12", day: "Dec 21")], symbol: "figure.run"),
        .kit(.scale(.init(now: 182, from: 184, goal: 176))), .kit(.scale(nil)), .kit(.tape(.init(now: 33.5, from: 34))),
        .kit(.gym([.cable, .rack(hasBench: true), .dumbbells])), .kit(.dumbbells(["5", "10"])),
        .kit(.plates([WeightPlate(45, metric: false)])),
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

    @Test("the moon stays under the words over the lifter's own kit, which are as white as it is")
    func moonUnderWords() {
        for case .kit(let kit) in pictures {
            let picture = HeaderPicture.kit(kit)
            let chart = CGRect(x: 0, y: 100, width: 393, height: picture.height(width: 393))
            let plate = picture.plate(in: chart)
            #expect(plate.middle.y - plate.radius >= chart.minY, "\(kit)")
        }
    }

    @Test("a picture has more room on a page of its own")
    func rooms() {
        let lifter = HeaderPicture.lifter("deadlift")
        #expect(lifter.height(width: 393, in: .step(760)) > lifter.height(width: 393))
    }

    @Test("over a row of pins the far mountains stay under the words")
    func lowMountains() {
        let picture = HeaderPicture.plates([], room: PlatePins.tall)
        #expect(picture.isPins)
        #expect(!HeaderPicture.lifter("back-squat").isPins)
        let floor: CGFloat = 400
        let clear = floor - picture.height(width: 402)
        let land = OpenSky.land(clear: clear, floor: floor)
        for peak in LandPainter.farUnderTitle {
            #expect(land.top + peak.y * land.height >= clear)
        }
    }
}
