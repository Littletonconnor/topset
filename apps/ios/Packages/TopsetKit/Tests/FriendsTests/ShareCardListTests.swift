import CoreGraphics
import Store
import Testing

@testable import Friends

@MainActor
@Suite("Share card rows")
struct ShareCardListTests {
    private func lines(_ count: Int) -> [SharedWorkout.Line] {
        (0..<count).map {
            SharedWorkout.Line(
                exerciseID: "lift-\($0)", name: "Lift \($0)", set: "100 × 5 @ 8", figure: "100 lb × 5",
                figureWithoutWeights: "3 sets")
        }
    }

    @Test("a square shows six lifts; past that its last row counts the rest")
    func square() {
        #expect(ShareCardList.fitted(lines(6), in: .square).shown.count == 6)
        #expect(ShareCardList.fitted(lines(6), in: .square).more == 0)
        let fitted = ShareCardList.fitted(lines(7), in: .square)
        #expect(fitted.shown.count == 5)
        #expect(fitted.more == 2)
    }

    @Test("a story holds ten")
    func story() {
        #expect(ShareCardList.fitted(lines(10), in: .story).more == 0)
        #expect(ShareCardList.fitted(lines(20), in: .story).more == 11)
    }

    @Test("rows share the room, and a short workout's rows don't stretch")
    func heights() {
        #expect(ShareCardList.rowHeight(1, in: .square) == 50)
        #expect(ShareCardList.rowHeight(6, in: .square) * 6 <= 194)
        #expect(ShareCardList.rowHeight(10, in: .story) * 10 <= 336.01)
    }
}
