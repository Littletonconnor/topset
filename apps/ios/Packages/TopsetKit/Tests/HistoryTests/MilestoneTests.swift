import Testing
import Training

@testable import History

@Suite("Milestone")
struct MilestoneTests {
    @Test("barbell lifts count in plates a side")
    func plates() {
        #expect(Milestone.next(above: 292, loading: .barbell) == Milestone(loadLb: 315, name: "Three plates"))
        #expect(Milestone.last(atOrBelow: 292, loading: .barbell).loadLb == 225)
        #expect(Milestone.next(above: 315, loading: .barbell).loadLb == 405)
        #expect(Milestone.next(above: 100, loading: .barbell).loadLb == 135)
        #expect(Milestone.last(atOrBelow: 20, loading: .barbell).loadLb == 0)
        #expect(Milestone.next(above: 20, loading: .barbell).loadLb == 45)
    }

    @Test("other lifts count in 25 lb steps, 10 under 50")
    func steps() {
        #expect(Milestone.next(above: 82, loading: .dumbbell) == Milestone(loadLb: 100, name: nil))
        #expect(Milestone.last(atOrBelow: 82, loading: .dumbbell).loadLb == 75)
        #expect(Milestone.next(above: 32, loading: .cable).loadLb == 40)
    }
}
