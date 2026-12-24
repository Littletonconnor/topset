import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Everyone on one level of the rack")
struct RackCrowdTests {
    private let bars = (0..<5).map { _ in RackBar(name: "", weight: nil, load: .plates([])) }
    private var layout: RackLayout { RackLayout(size: CGSize(width: 393, height: 560), top: 130, bars: bars) }

    private func crowd(_ count: Int) -> RackCrowd? {
        RackCrowd.all((0..<count).map { LevelStander(id: "\($0)", level: 2) }, bars: bars, layout: layout).first
    }

    @Test("every face is drawn, in the pin and between the uprights", arguments: [1, 2, 5, 6, 9, 14])
    func everyone(count: Int) throws {
        let crowd = try #require(crowd(count))
        #expect(crowd.faces.map(\.id) == (0..<count).map(String.init))
        let edge = crowd.faceSize / 2
        for face in crowd.faces {
            let box = CGRect(
                x: face.middle.x - edge, y: face.middle.y - edge, width: edge * 2, height: edge * 2)
            #expect(crowd.outline.frame.insetBy(dx: -0.01, dy: -0.01).contains(box))
        }
        #expect(crowd.outline.frame.minX >= layout.middle - layout.half - RackLayout.collar - 0.01)
        #expect(crowd.outline.frame.height < layout.step)
    }

    @Test("up to five share one row, more take two")
    func rows() throws {
        #expect(try #require(crowd(5)).outline.rise == 0)
        let six = try #require(crowd(6))
        #expect(Set(six.faces.map(\.middle.y)).count == 2)
    }

    @Test("a short phone keeps everyone in one row, overlapping, below the next bar")
    func short() throws {
        let layout = RackLayout(size: CGSize(width: 375, height: 390), top: 160, bars: bars)
        let people = (0..<9).map { LevelStander(id: "\($0)", level: 2) }
        let crowd = try #require(RackCrowd.all(people, bars: bars, layout: layout).first)
        #expect(crowd.outline.rise == 0 && crowd.faces.count == 9)
        #expect(crowd.outline.frame.height < layout.step)
    }

    @Test("each level has a pin of its own, and one nobody is on has none")
    func levels() {
        let people = [LevelStander(id: "a", level: 1), .init(id: "b", level: 4), .init(id: "c", level: 9)]
        #expect(RackCrowd.all(people, bars: bars, layout: layout).map(\.level) == [1, 4])
    }
}
