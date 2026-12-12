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

    @Test("one session is a starting line, named by its set")
    func one() throws {
        let history = history([(250, 4)])
        let latest = try #require(history.latest)
        let sentence = ProgressHero.sentence(steps: history.steps(since: day(0)), latest: latest)
        #expect(sentence == "From 250 × 4. This is your starting line.")
    }

    @Test("a climb says how far, since when, and how many new bests")
    func climb() throws {
        let history = history([(200, 4), (210, 4), (205, 4), (220, 4)])
        let latest = try #require(history.latest)
        let since = day(0).formatted(.dateTime.day().month(.abbreviated))
        let sentence = ProgressHero.sentence(steps: history.steps(since: day(0)), latest: latest)
        #expect(sentence == "Up 22 lb since \(since), with 2 new bests.")
    }

    @Test("a lower day says the best still stands")
    func lower() throws {
        let history = history([(220, 4), (200, 4)])
        let latest = try #require(history.latest)
        let since = day(0).formatted(.dateTime.day().month(.abbreviated))
        let sentence = ProgressHero.sentence(steps: history.steps(since: day(0)), latest: latest)
        #expect(sentence == "22 lb under \(since). Your best is 249.")
    }
}
