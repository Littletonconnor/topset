import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Exercise screen")
struct ExerciseScreenTests {
    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    func single(_ load: Double) -> SetInput { SetInput(type: .working, loadLb: load, reps: 1, rpe: nil) }

    @Test("the hero and the climb aim at the milestone above the best, not the latest")
    func milestoneFromBest() {
        let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        // Singles: e1RM equals the load. Best 320, latest 300.
        let history = ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [single(320)]),
                (id: "b", date: day(7), sets: [single(300)]),
            ], traits: traits)
        let figures = ExerciseHistory.Figures(history, since: day(0))
        #expect(ExerciseScreen.milestone(figures, loading: .barbell).loadLb == 405)
    }

    @Test("the chart card says how far the estimate moved, in green only when it went up")
    func change() {
        let since = day(0).formatted(.dateTime.month(.abbreviated).day())
        #expect(ExerciseScreen.change(20, since: day(0)) == .change("20 lb", up: true, since: "since \(since)"))
        #expect(ExerciseScreen.change(-5, since: day(0)) == .change("5 lb lower", up: false, since: "since \(since)"))
        #expect(ExerciseScreen.change(0.2, since: day(0)) == .note("Level since \(since)"))
    }

    @Test("back after three weeks off under the best, the card says the best still stands")
    func backAfterBreak() {
        let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        let back = ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [single(264)]),
                (id: "b", date: day(7), sets: [single(260)]),
                (id: "c", date: day(35), sets: [single(250)]),
            ], traits: traits)
        let date = day(0).formatted(.dateTime.month(.abbreviated).day())
        #expect(ExerciseScreen.backAfterBreak(back) == "Your best is still 264 lb, from \(date).")
        let steady = ExerciseHistory(
            [(id: "a", date: day(0), sets: [single(264)]), (id: "b", date: day(7), sets: [single(250)])],
            traits: traits)
        #expect(ExerciseScreen.backAfterBreak(steady) == nil)
    }
}
