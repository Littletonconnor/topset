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
                exerciseID: "lift-\($0)", name: "Lift \($0)", figure: "100 lb × 5", figureWithoutWeights: "3 sets")
        }
    }

    @Test("a post lists every lift of a long workout; past twelve its last row counts the rest")
    func post() {
        #expect(ShareCardList.fitted(lines(12), in: .post).more == 0)
        let fitted = ShareCardList.fitted(lines(14), in: .post)
        #expect(fitted.shown.count == 11)
        #expect(fitted.more == 3)
    }

    @Test("a story holds eight, closer together when there are many")
    func story() {
        #expect(ShareCardList.fitted(lines(8), in: .story).more == 0)
        #expect(ShareCardList.fitted(lines(9), in: .story).more == 2)
        #expect(ShareCardList.rowHeight(8, in: .story) < ShareCardList.rowHeight(5, in: .story))
    }

    @Test("the picture's height counts the rows it draws, the one for the rest included")
    func height() {
        #expect(ShareCardList.height(of: lines(3), in: .post) == 111)
        #expect(ShareCardList.height(of: lines(20), in: .post) == ShareCardList.height(of: lines(12), in: .post))
    }
}
