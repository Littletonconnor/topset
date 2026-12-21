import Foundation
import Testing

@testable import Training

@Suite("The same run recorded twice")
struct RunMatchTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("a watch and a phone app on one outing match")
    func same() {
        #expect(RunMatch.same((start, 5000), (start.addingTimeInterval(90), 5150)))
    }

    @Test("two runs the same day, or one much longer, don't")
    func different() {
        #expect(!RunMatch.same((start, 5000), (start.addingTimeInterval(3600), 5000)))
        #expect(!RunMatch.same((start, 5000), (start.addingTimeInterval(30), 5600)))
        #expect(!RunMatch.same((start, 0), (start, 0)))
    }
}
