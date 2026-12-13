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

    @Test("the climb's header says how far the estimate moved in the window, and nothing for one session")
    func changeText() {
        let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        let history = ExerciseHistory(
            [
                (id: "a", date: day(0), sets: [single(300)]),
                (id: "b", date: day(7), sets: [single(320)]),
            ], traits: traits)
        let steps = ExerciseHistory.Figures(history, since: day(0)).steps
        let since = day(0).formatted(.dateTime.day().month(.abbreviated))
        #expect(ExerciseScreen.changeText(steps) == "+20 lb since \(since)")
        #expect(ExerciseScreen.changeText(Array(steps.prefix(1))) == nil)
    }

    @Test("the weight and reps sentence says what changed since last time")
    func workSentence() {
        let before = ExerciseHistory.Work(id: "a", date: day(0), topLoadLb: 250, reps: [4, 4, 4, 4])
        let more = ExerciseHistory.Work(id: "b", date: day(7), topLoadLb: 250, reps: [5, 5, 4, 4])
        let heavier = ExerciseHistory.Work(id: "c", date: day(14), topLoadLb: 260, reps: [4, 4, 4])
        let reps = ExerciseScreen.workSentence(last: more, previous: before)
        let load = ExerciseScreen.workSentence(last: heavier, previous: more)
        #expect(reps == "250 lb for 18 reps, 2 more than last time.")
        #expect(load == "Up to 260 lb, 10 more than last time.")
    }

    @Test("one session names its date and one more rep on its best set, never 'today'")
    func nextTime() {
        let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        let history = ExerciseHistory(
            [
                (
                    id: "a", date: day(0),
                    sets: [
                        SetInput(type: .working, loadLb: 40, reps: 5, rpe: nil),
                        SetInput(type: .working, loadLb: 45, reps: 5, rpe: nil),
                    ]
                )
            ], traits: traits)
        let date = day(0).formatted(.dateTime.day().month(.abbreviated))
        #expect(
            ExerciseScreen.nextTimeText(history.latest)
                == "Your chart starts next session. To beat \(date), try 45 × 6.")
    }
}
