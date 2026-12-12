import Testing
import Training

@testable import History

@Suite("Milestone")
struct MilestoneTests {
    @Test("barbell lifts climb plate loads: the bar, 10s, 25s, then 45s a side")
    func plates() {
        #expect(Milestone.next(above: 292, loading: .barbell) == Milestone(loadLb: 315, plates: "three 45s a side"))
        #expect(Milestone.last(atOrBelow: 292, loading: .barbell).loadLb == 225)
        #expect(Milestone.next(above: 315, loading: .barbell).loadLb == 405)
        #expect(Milestone.next(above: 100, loading: .barbell) == Milestone(loadLb: 135, plates: "one 45 a side"))
        #expect(Milestone.last(atOrBelow: 20, loading: .barbell).loadLb == 0)
        #expect(Milestone.next(above: 20, loading: .barbell).loadLb == 45)
    }

    @Test("a light barbell lift aims at the next plate load, not one plate away")
    func light() {
        #expect(Milestone.next(above: 53, loading: .barbell) == Milestone(loadLb: 65, plates: "a 10 a side"))
        #expect(Milestone.last(atOrBelow: 53, loading: .barbell).loadLb == 45)
        #expect(Milestone.next(above: 65, loading: .barbell) == Milestone(loadLb: 95, plates: "a 25 a side"))
        #expect(Milestone.last(atOrBelow: 120, loading: .barbell).loadLb == 95)
    }

    @Test("other lifts count in 25 lb steps, 10 under 50")
    func steps() {
        #expect(Milestone.next(above: 82, loading: .dumbbell) == Milestone(loadLb: 100, plates: nil))
        #expect(Milestone.last(atOrBelow: 82, loading: .dumbbell).loadLb == 75)
        #expect(Milestone.next(above: 32, loading: .cable).loadLb == 40)
    }
}
