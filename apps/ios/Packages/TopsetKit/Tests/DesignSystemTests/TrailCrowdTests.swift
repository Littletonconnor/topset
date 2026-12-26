import SwiftUI
import Testing

@testable import DesignSystem

@MainActor
@Suite("Everyone on the trail can be seen")
struct TrailCrowdTests {
    private func strip(_ metres: [Double], width: CGFloat = 358, face: CGFloat = 48) -> [TrailCrowd.Spot] {
        crowd(metres, width: width, face: face).spots
    }

    private func crowd(
        _ metres: [Double], width: CGFloat = 358, face: CGFloat = 48
    ) -> (spots: [TrailCrowd.Spot], pins: [TrailCrowd.Pin]) {
        let walkers = metres.enumerated().map { TrailWalker(id: "\($0)", metres: $1) }
        let shape = TrailShape(
            room: PictureRoom(CGSize(width: width, height: 240), place: .card), furthest: metres.max() ?? 0,
            faceSize: face)
        let crowd = TrailCrowd(walkers, width: width) { metres in
            let across = shape.across(metres)
            return .init(tip: CGPoint(x: across, y: shape.path(at: across)), face: face)
        }
        return (walkers.compactMap { crowd.spots[$0.id] }, crowd.pins)
    }

    @Test(
        "at least two thirds of every face shows, level at the start, level further on or close together",
        arguments: [
            [0, 0], [5000, 5000], [5000, 5150], [0, 0, 0, 0], [0, 200, 400, 9000], [3000, 3000, 3300, 8000],
        ])
    func seen(metres: [Double]) {
        let spots = strip(metres)
        #expect(spots.count == metres.count)
        for (index, one) in spots.enumerated() {
            for other in spots.dropFirst(index + 1) {
                let apart = hypot(one.center.x - other.center.x, one.center.y - other.center.y)
                #expect(apart >= 52 * 0.6)
            }
        }
    }

    @Test("nobody touches the picture's edge", arguments: [18, 26, 36, 48])
    func edges(face: CGFloat) {
        for metres in [[0.0], [0, 0], [0, 0, 0], [0, 20_000, 20_000]] {
            for spot in strip(metres, face: face) {
                #expect(spot.center.x - face / 2 >= 6)
                #expect(spot.center.x + face / 2 <= 352)
            }
        }
    }

    @Test("people who are level share one pin, its point under their faces; people apart have one each")
    func pins() throws {
        let level = crowd([0, 0])
        #expect(level.pins.count == 1)
        let outline = try #require(level.pins.first?.outline)
        #expect(outline.tip.x >= level.spots[0].center.x && outline.tip.x <= level.spots[1].center.x)
        #expect(crowd([1000, 9000]).pins.count == 2)
    }

    @Test("every face is inside its pin's white, however many share it", arguments: [1, 2, 3, 6])
    func inside(people: Int) throws {
        let level = crowd(Array(repeating: 4000, count: people), face: 36)
        let outline = try #require(level.pins.first?.outline)
        for spot in level.spots {
            let face = CGRect(x: spot.center.x - 18, y: spot.center.y - 18, width: 36, height: 36)
            #expect(outline.frame.contains(face))
            #expect(outline.path.contains(spot.center))
        }
        #expect(abs(outline.path.boundingRect.maxY - outline.tip.y) < 0.5)
    }

    @Test("a dozen people level in a narrow picture close up but stay inside it")
    func dozen() {
        let spots = strip(Array(repeating: 0, count: 12), width: 170, face: 30)
        #expect(spots.allSatisfy { $0.center.x >= 15 && $0.center.x <= 155 })
        #expect(Set(spots.map(\.center.x)).count == 12)
    }
}
