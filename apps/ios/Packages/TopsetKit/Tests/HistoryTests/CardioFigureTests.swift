import Contracts
import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("The figures under cardio's sky")
struct CardioFigureTests {
    private let now = CardioSamples.now

    private func figures(_ runs: [RunSummary], kind: CardioGroup = .runs) -> [CardioFigure] {
        let runs = runs.sorted { $0.startedAt > $1.startedAt }
        return CardioFigure.all(runs, measure: CardioMeasure(runs, kind: kind), unit: .mi, now: now)
    }

    @Test("the longest and the heart rate, which no chart says")
    func all() {
        let all = figures([
            .run("2026-10-05", miles: 5, minutes: 50, bpm: 150), .run("2026-12-14", miles: 4, minutes: 38, bpm: 146),
            .run("2026-12-21", miles: 4, minutes: 38, bpm: 140),
        ])
        #expect(all.map(\.title) == ["Longest", "Heart rate"])
        #expect(all.map(\.value) == ["5 mi", "143 bpm"])
        #expect(all.map(\.detail) == ["Mon, Oct 5", "Your average"])
        // The only one is its own longest.
        #expect(figures([.walk("2026-12-21", miles: 1)], kind: .walks).isEmpty)
    }

    @Test("a class has its longest in time")
    func classes() {
        let all = figures(
            [.piece("spin-bike", "2026-12-14", minutes: 45), .piece("spin-bike", "2026-12-21", minutes: 40)],
            kind: .rides)
        #expect(all.map(\.value) == ["45 min"])
    }

    @Test("one run's own, each only when it was measured")
    func one() {
        var run = RunSummary.run("2026-12-20", miles: 5, minutes: 46.5, bpm: 146)
        run.detail?.elevationGainM = 36
        run.source = "Apple Watch"
        let all = CardioFigure.of(run, unit: .mi)
        #expect(all.map(\.title) == ["Mile time", "Heart rate", "Climb", "Recorded by"])
        #expect(all.map(\.value) == ["9:18", "146 bpm", "118 ft", "Apple Watch"])
        #expect(all[1].detail == "Up to 158")
        #expect(CardioFigure.of(.piece("spin-bike", "2026-12-21", minutes: 40), unit: .mi).isEmpty)
    }
}
