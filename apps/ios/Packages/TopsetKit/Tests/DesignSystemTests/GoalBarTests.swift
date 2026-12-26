import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A goal on the bar")
struct GoalBarTests {
    @Test("a goal's plates to go stop where the sleeve does")
    func goalBar() {
        let big = WeightPlate(45, metric: false)
        let now = Array(repeating: big, count: 9)
        #expect(GoalBar.fitting([big, big], beyond: now).isEmpty)
        #expect(GoalBar.fitting([big, big], beyond: Array(now.prefix(4))).count == 2)
        #expect(GoalBar.gap(now) < GoalBar.gap([big]) && GoalBar.gap([big]) == 95)
    }
}
