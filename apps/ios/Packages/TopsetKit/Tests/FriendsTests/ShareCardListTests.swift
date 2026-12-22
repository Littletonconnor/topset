import Store
import Testing

@testable import Friends

@MainActor
@Suite("Share card rows")
struct ShareCardListTests {
    private func lines(_ count: Int) -> [ShareMoment.Line] {
        (0..<count).map { ShareMoment.Line(name: "Lift \($0)", figure: "100 × 5", figureWithoutWeights: "3 sets") }
    }

    @Test("a square shows six lifts; past that its last row counts the rest")
    func square() {
        #expect(ShareCardList.fitted(lines(6), in: .square).shown.count == 6)
        #expect(ShareCardList.fitted(lines(6), in: .square).more == 0)
        let fitted = ShareCardList.fitted(lines(7), in: .square)
        #expect(fitted.shown.count == 5)
        #expect(fitted.more == 2)
    }

    @Test("a story holds fourteen")
    func story() {
        #expect(ShareCardList.fitted(lines(14), in: .story).more == 0)
        #expect(ShareCardList.fitted(lines(20), in: .story).more == 7)
    }
}
