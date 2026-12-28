import CoreGraphics
import Store
import Testing
import Training

@testable import Friends

@MainActor
@Suite("Share card")
struct ShareCardTests {
    private func workout(_ count: Int) -> ShareMoment {
        .workout(
            SharedWorkout(
                name: "Lower", detail: "",
                lines: (0..<count).map {
                    .init(exerciseID: "lift-\($0)", name: "Lift", figure: "", figureWithoutWeights: "")
                }))
    }

    @Test("a post grows with its lifts, and its scene stays the same size")
    func post() {
        #expect(ShareCard.height(of: workout(7), in: .post) > ShareCard.height(of: workout(3), in: .post))
        #expect(ShareCard.landHeight(of: workout(7), in: .post) == ShareCard.landHeight(of: workout(3), in: .post))
    }

    @Test(
        "a story is 9 by 16, with room for the words over the lifters however many lifts there are", arguments: 1...20)
    func story(count: Int) {
        #expect(ShareCard.height(of: workout(count), in: .story) == 640)
        // The title ends 152 points down, and the lifters stand in the last 119.
        #expect(ShareCard.landHeight(of: workout(count), in: .story) >= 271)
    }
}
