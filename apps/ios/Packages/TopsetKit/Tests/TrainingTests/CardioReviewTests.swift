import Testing

@testable import Training

@Suite("A row against the last few")
struct CardioReviewTests {
    @Test("meters further and seconds faster per 500 m than the last four")
    func compares() throws {
        let review = try #require(
            CardioReview(metres: 4000, seconds: 960, earlier: [(3900, 975), (3900, 975), (0, 900)]))
        #expect(review.distance == 100)
        #expect(review.split == 5)
    }

    @Test("one earlier row, or no meters, says nothing")
    func tooFew() {
        #expect(CardioReview(metres: 4000, seconds: 960, earlier: [(3900, 975)]) == nil)
        #expect(CardioReview(metres: 0, seconds: 960, earlier: [(3900, 975), (3900, 975)]) == nil)
    }
}
