import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Climb chart")
struct ClimbChartTests {
    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    @Test("a best from before the window stays inside the chart")
    func bestBeforeWindow() {
        let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        let loads: [Double] = [300, 260, 262, 264]
        let history = ExerciseHistory(
            loads.enumerated().map { index, load in
                let input = SetInput(type: .working, loadLb: load, reps: 1, rpe: nil)
                return (id: "s\(index)", date: day(index * 7), sets: [input])
            }, traits: traits)
        let figures = ExerciseHistory.Figures(history, since: day(5))
        let milestone = Milestone.next(above: 264, loading: .barbell)
        let domain = ClimbChart.domain(figures, milestone: milestone)
        let bests = Set(figures.steps.map(\.bestLb))
        #expect(bests == [300])
        #expect(domain.contains(300))
        #expect(domain.contains(315))
        #expect(domain.contains(260))
    }

    @Test("dragging picks the closest session")
    func nearest() {
        let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        let history = ExerciseHistory(
            [0, 7, 14].map { offset in
                let input = SetInput(type: .working, loadLb: 200, reps: 5, rpe: nil)
                return (id: "s\(offset)", date: day(offset), sets: [input])
            }, traits: traits)
        let steps = history.steps(since: .distantPast)
        #expect(ClimbChart.nearest(day(-3), in: steps)?.id == "s0")
        #expect(ClimbChart.nearest(day(5), in: steps)?.id == "s7")
        #expect(ClimbChart.nearest(day(11), in: steps)?.id == "s14")
        #expect(ClimbChart.nearest(day(30), in: steps)?.id == "s14")
        #expect(ClimbChart.nearest(day(0), in: []) == nil)
    }
}
