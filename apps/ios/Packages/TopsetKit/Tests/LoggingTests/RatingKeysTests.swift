import Testing
import Training

@testable import Logging

@Suite("Rating keys")
struct RatingKeysTests {
    @Test("each key says what it means in the lifter's scale")
    func meaning() {
        #expect([6.0, 8, 10].map { RatingKeys.meaning($0, .rpe) } == ["4+ left", "2 left", "Max"])
        #expect([6.0, 8, 10].map { RatingKeys.meaning($0, .repsLeft) } == ["left", "left", "all out"])
    }
}
