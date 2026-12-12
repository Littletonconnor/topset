import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Progress hero")
struct ProgressHeroTests {
    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    func history(_ loads: [(Double, Int)]) -> ExerciseHistory {
        let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
        return ExerciseHistory(
            loads.enumerated().map { index, set in
                let input = SetInput(type: .working, loadLb: set.0, reps: set.1, rpe: nil)
                return (id: "s\(index)", date: day(index * 7), sets: [input])
            }, traits: traits)
    }

    @Test("one session names its set and says a set without RPE counts to failure")
    func one() throws {
        let history = history([(45, 5)])
        let latest = try #require(history.latest)
        let sentence = ProgressHero.sentence(steps: history.steps(since: day(0)), latest: latest, sessions: 1)
        #expect(sentence == "From 45 × 5, your first session. With no RPE logged, it counts as a set to failure.")
        let windowOnly = ProgressHero.sentence(steps: history.steps(since: day(0)), latest: latest, sessions: 4)
        #expect(windowOnly.hasPrefix("From 45 × 5, the only session in this window."))
    }

    @Test("the next milestone says how far and which plates")
    func toGo() {
        let next = Milestone.next(above: 53, loading: .barbell)
        #expect(ProgressHero.toGoText(next, best: 53) == "12 lb to go · a 10 a side")
        #expect(ProgressHero.toGoText(Milestone.next(above: 82, loading: .dumbbell), best: 82) == "18 lb to go")
    }

    @Test("a barbell lift logged under the empty bar draws no bar")
    func underBar() {
        #expect(ExerciseScreen.barGym(history([(40, 5), (45, 5)]), gym: .standard, loading: .barbell) == nil)
        #expect(ExerciseScreen.barGym(history([(45, 5)]), gym: .standard, loading: .barbell) == .standard)
        #expect(ExerciseScreen.barGym(history([(45, 5)]), gym: .standard, loading: .dumbbell) == nil)
    }

    @Test("a climb says how far, since when, and how many new bests")
    func climb() throws {
        let history = history([(200, 4), (210, 4), (205, 4), (220, 4)])
        let latest = try #require(history.latest)
        let since = day(0).formatted(.dateTime.day().month(.abbreviated))
        let sentence = ProgressHero.sentence(steps: history.steps(since: day(0)), latest: latest, sessions: 4)
        #expect(sentence == "Up 22 lb since \(since), with 2 new bests.")
    }

    @Test("a lower day says the best still stands")
    func lower() throws {
        let history = history([(220, 4), (200, 4)])
        let latest = try #require(history.latest)
        let since = day(0).formatted(.dateTime.day().month(.abbreviated))
        let sentence = ProgressHero.sentence(steps: history.steps(since: day(0)), latest: latest, sessions: 4)
        #expect(sentence == "22 lb under \(since). Your best is 249.")
    }
}
