import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("On the way to a flag")
struct GoalRunTests {
    private func layout(_ share: Double, width: CGFloat = 370) -> GoalRunLayout {
        GoalRunLayout(size: CGSize(width: width, height: 190), share: share)
    }

    @Test("the lifter gets nearer the flag, and only one who made it is past it")
    func way() {
        let steps = [0, 0.25, 0.5, 0.75, 0.99].map { layout($0) }
        #expect(zip(steps, steps.dropFirst()).allSatisfy { $0.here < $1.here })
        #expect(steps.allSatisfy { $0.here < $0.flag })
        #expect(layout(1).here > layout(1).flag)
    }

    @Test("the lifter and the flag stay in the picture", arguments: [288.0, 343, 370, 600])
    func inside(width: CGFloat) {
        for share in [0, 0.5, 1] {
            let place = layout(share, width: width)
            #expect(place.here >= 40)
            #expect(place.here + 40 <= width)
            #expect(place.flag + 26 <= width)
        }
    }
}
