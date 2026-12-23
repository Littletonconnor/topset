import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Everyone on the trail can be seen")
struct TrailCrowdTests {
    private func strip(_ metres: [Double], width: CGFloat = 358, face: CGFloat = 48) -> [TrailCrowd.Spot] {
        let walkers = metres.enumerated().map { TrailWalker(id: "\($0)", metres: $1) }
        let shape = TrailShape(size: CGSize(width: width, height: 240), furthest: metres.max() ?? 0, faceSize: face)
        let crowd = TrailCrowd(walkers, width: width) { metres in
            let across = shape.across(metres)
            return .init(tip: CGPoint(x: across, y: shape.path(at: across)), face: face)
        }
        return walkers.compactMap { crowd.spots[$0.id] }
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

    @Test("people who are level share one pointer, under their faces; people apart have one each")
    func pointers() throws {
        let level = strip([0, 0])
        #expect(level.compactMap(\.tip).count == 1)
        let tip = try #require(level.compactMap(\.tip).first)
        #expect(tip.x >= level[0].center.x && tip.x <= level[1].center.x)
        #expect(strip([1000, 9000]).compactMap(\.tip).count == 2)
    }

    @Test("a dozen people level in a narrow picture close up but stay inside it")
    func dozen() {
        let spots = strip(Array(repeating: 0, count: 12), width: 170, face: 30)
        #expect(spots.allSatisfy { $0.center.x >= 15 && $0.center.x <= 155 })
        #expect(Set(spots.map(\.center.x)).count == 12)
    }
}
