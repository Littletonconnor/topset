import Foundation
import Store
import Testing
import Training

@testable import Logging

@Suite("Past sessions")
struct PastSessionTests {
    private let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)

    private func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_796_000_000 + Double(offset) * 86_400) }

    private func work(_ load: Double, _ reps: [Int], rpe: Double? = nil) -> [SetInput] {
        [SetInput(type: .warmup, loadLb: 135, reps: 5, rpe: nil)]
            + reps.map { SetInput(type: .working, loadLb: load, reps: $0, rpe: rpe) }
    }

    @Test("lists the last three sessions before the workout, newest first, skipping warm-ups")
    func recent() {
        let history = ExerciseHistory(
            [
                ("a", day(1), work(220, [6, 6, 5])), ("b", day(4), work(225, [6, 6, 5], rpe: 8)),
                ("c", day(8), work(230, [6, 6, 5, 5])), ("d", day(11), work(235, [5])),
                ("e", day(15), work(240, [5])),
            ],
            traits: traits)
        let sessions = PastSession.recent(from: history, before: day(14))
        #expect(sessions.map(\.id) == ["d", "c", "b"])
        #expect(sessions[1].sets == "230 × 6 · 6 · 5 · 5")
        #expect(sessions[2].effort == "RPE 8")
        #expect(sessions[0].max?.hasPrefix("max ") == true)
    }

    @Test("no history, no rows")
    func empty() {
        #expect(PastSession.recent(from: ExerciseHistory(sessions: []), before: day(1)).isEmpty)
    }
}
