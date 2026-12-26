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

    @Test("a mile time over the last four weeks, against two months ago")
    func faster() throws {
        let all = figures([
            .run("2026-10-05", miles: 5, minutes: 50, bpm: 150), .run("2026-12-14", miles: 4, minutes: 38, bpm: 146),
            .run("2026-12-21", miles: 4, minutes: 38, bpm: 140),
        ])
        #expect(all.map(\.title) == ["Mile time", "Longest", "Heart rate"])
        #expect(all.map(\.value) == ["9:30", "5 mi", "143 bpm"])
        #expect(all[0].gained == "0:30 faster" && all[0].detail == "since October")
        #expect(all[1].detail == "Mon, Oct 5")
    }

    @Test("slower is said plainly, and level reads as the same")
    func slower() {
        let slower = figures([.run("2026-10-05", miles: 4, minutes: 36), .run("2026-12-21", miles: 4, minutes: 38)])
        #expect(slower[0].gained == nil && slower[0].detail == "0:30 slower since October")
        let same = figures([.run("2026-11-05", miles: 4, minutes: 38), .run("2026-12-21", miles: 4, minutes: 38)])
        #expect(same[0].detail == "Same since November")
    }

    @Test("a ride's gain is a speed, a new kind says it is an average, and one alone has no longest")
    func rides() {
        let rides = figures(
            [
                .piece("stationary-bike", "2026-10-05", minutes: 60, miles: 12),
                .piece("stationary-bike", "2026-12-21", minutes: 60, miles: 13.5),
            ], kind: .rides)
        #expect(rides[0].title == "Speed" && rides[0].value == "13.5 mph" && rides[0].gained == "1.5 mph")
        let first = figures([.walk("2026-12-21", miles: 1)], kind: .walks)
        #expect(first.map(\.detail) == ["Your average"])
    }

    @Test("a class has its longest in time and no speed")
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
