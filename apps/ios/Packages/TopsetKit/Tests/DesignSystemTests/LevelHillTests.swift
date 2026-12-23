import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Levels as a hill")
struct LevelHillTests {
    private let layout = LevelHillLayout(size: CGSize(width: 370, height: 184), levels: 5, faceSize: 32)

    @Test("each level is higher up the hill and further along it")
    func climbs() {
        let places = (0..<5).map { level in
            let stander = LevelStander(id: "a", level: level)
            return layout.place(of: stander, among: [stander])
        }
        #expect(places.map(\.x) == places.map(\.x).sorted())
        #expect(places.map(\.y) == places.map(\.y).sorted(by: >))
    }

    @Test("people on one level stand side by side, all of them inside the picture", arguments: [1, 2, 3, 6])
    func beside(count: Int) {
        for level in 0..<5 {
            let all = (0..<count).map { LevelStander(id: "\($0)", level: level) }
            let places = all.map { layout.place(of: $0, among: all) }
            #expect(places.map(\.x) == places.map(\.x).sorted())
            #expect(places.allSatisfy { $0.x >= 16 && $0.x <= 354 && $0.y > 20 })
        }
    }
}
