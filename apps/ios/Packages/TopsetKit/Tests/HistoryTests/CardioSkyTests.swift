import Contracts
import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("What the sky over cardio says")
struct CardioSkyTests {
    private let now = CardioSamples.now

    private func sky(_ runs: [RunSummary], kind: CardioGroup? = .runs) -> CardioSky {
        let runs = runs.sorted { $0.startedAt > $1.startedAt }
        return CardioSky(runs, kind: kind, measure: CardioMeasure(runs, kind: kind), now: now)
    }

    /// Runs on the Mondays `back` weeks ago, each a mile longer the longer ago it was.
    private func mondays(_ back: [Int]) -> [RunSummary] {
        back.map { .run(LocalDay.adding(-7 * $0, to: "2026-12-21"), miles: Double($0 + 1)) }
    }

    @Test("a first week is its days, with the latest marked")
    func firstWeek() {
        let sky = sky(
            [
                .walk("2026-12-21", miles: 1.1), .walk("2026-12-23", miles: 2.4), .walk("2026-12-24", miles: 0.8),
            ], kind: .walks)
        #expect(sky.number == "4.3" && sky.unit == "mi")
        #expect(sky.note == "Your first week")
        #expect(sky.bars.map(\.label) == ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"])
        #expect(sky.bars.map(\.isEmpty) == [false, true, false, false, true, true, true])
        #expect(sky.bars[2].share == 1)
        #expect(sky.marked == "2026-12-24")
        #expect(sky.ground + sky.groundMore == "3 days this week")
    }

    @Test("then a bar for each of the last eight weeks, this one marked and set against the last")
    func weeks() {
        let sky = sky(mondays(Array(0...9)))
        #expect(sky.bars.count == 8)
        #expect(sky.number == "1" && sky.note == "This week · 2 last week")
        #expect(sky.marked == sky.bars.last?.id)
        #expect(sky.bars.first?.label == "Nov 2" && sky.bars.last?.label == "This week")
        #expect(sky.bars[1].label == nil)
        #expect(sky.bars.first?.share == 1)
        #expect(sky.ground == "8 of 8 weeks")
    }

    @Test("a week off keeps its gap, and two weeks draw no empty ones before them")
    func gaps() {
        #expect(sky(mondays([0, 2])).bars.map(\.isEmpty) == [false, true, false])
        let two = sky(mondays([0, 1]))
        #expect(two.bars.count == 2)
        #expect(two.bars.first?.label == nil)
        #expect(two.groundMore.isEmpty)
    }

    @Test("a week with nothing yet leads with the last one, never with zero")
    func quietWeek() {
        let sky = sky(mondays([1, 2, 3]))
        #expect(sky.number == "2" && sky.note == "Last week")
        #expect(sky.marked == "2026-12-14")
        #expect(sky.bars.last?.isEmpty == true)
    }

    @Test("left alone for months, the chart ends on the last week there was one")
    func away() {
        let sky = sky(mondays([20, 21]))
        #expect(sky.bars.count == 2)
        #expect(sky.bars.allSatisfy { !$0.isEmpty })
        #expect(sky.bars.last?.label == "Aug 3")
        #expect(sky.note == "Aug 3–9")
    }

    @Test("a class, and everything together, count minutes")
    func time() {
        let classes = ["2026-12-14", "2026-12-22"].map { RunSummary.piece("spin-bike", $0, minutes: 45) }
        #expect(sky(classes, kind: .rides).unit == "min")
        let all = sky(classes + [.run("2026-12-21", miles: 3), .run("2026-12-07", miles: 3)], kind: nil)
        #expect(all.title == "Cardio")
        #expect(all.number == "75" && all.note == "This week · 45 last week")
        #expect(all.groundMore == " · 2 days this week")
    }

    @Test("a week of only classes is never zero miles")
    func onlyClassesThisWeek() {
        let rides: [RunSummary] = [
            .piece("spin-bike", "2026-12-22", minutes: 45),
            .piece("stationary-bike", "2026-12-15", minutes: 40, miles: 9),
            .piece("stationary-bike", "2026-12-08", minutes: 40, miles: 9),
        ]
        #expect(sky(rides, kind: .rides).number == "45")
    }

    // MARK: One of them

    private func run(_ seconds: [Double], last: (miles: Double, seconds: Double)? = nil) -> RunSummary {
        var run = RunSummary.run("2026-12-20", miles: Double(seconds.count) + (last?.miles ?? 0), minutes: 53)
        var splits = seconds.map {
            RunDetailRecord.Split(meters: RunUnit.mi.metres, seconds: Int($0), avgBpm: nil)
        }
        if let last {
            splits.append(.init(meters: last.miles * RunUnit.mi.metres, seconds: Int(last.seconds), avgBpm: nil))
        }
        run.detail = RunDetailRecord(avgBpm: 146, maxBpm: 158, elevationGainM: nil, splits: splits)
        return run
    }

    private func sky(_ run: RunSummary, records: [CardioRecord] = []) -> CardioSky {
        CardioSky(run, records: records, unit: .mi, now: now)
    }

    @Test("a run is a bar a mile, taller the faster, with the fastest marked")
    func miles() {
        let sky = sky(run([568, 564, 560, 559, 545], last: (0.7, 387)))
        #expect(sky.number == "5.7" && sky.note == "53:00 · Sun, Dec 20")
        #expect(sky.bars.map(\.top) == ["9:28", "9:24", "9:20", "9:19", "9:05", "9:13"])
        #expect(sky.bars.map(\.label) == ["1", "2", "3", "4", "5", "5.7"])
        #expect(sky.marked == "4")
        #expect(sky.bars[0].share < sky.bars[1].share && sky.bars[4].share == 1)
        #expect(sky.ground + sky.groundMore == "Mile 5 was your fastest")
    }

    @Test("a quick last stretch never stands over the fastest mile, and a few steps are no split")
    func lastPiece() {
        let quick = sky(run([600, 590], last: (0.5, 200)))
        #expect(quick.marked == "1")
        #expect((quick.bars.last?.share ?? 1) < 1)
        #expect(sky(run([600, 590], last: (0.05, 30))).bars.count == 2)
    }

    @Test("one mile, a class or a ride has no bars, and the ground says what it can")
    func alone() {
        #expect(sky(run([600])).bars.isEmpty)
        let spin = sky(.piece("spin-bike", "2026-12-22", minutes: 40))
        #expect(spin.number == "40" && spin.unit == "min" && spin.note == "Tue, Dec 22")
        #expect(!spin.ground.isEmpty)
        let best = CardioRecord(title: "Fastest ride", value: "13.4 mph", amount: 13.4, localDate: "2026-12-23")
        let ride = sky(.piece("stationary-bike", "2026-12-23", minutes: 40, miles: 9), records: [best])
        #expect(ride.ground + ride.groundMore == "Your fastest ride so far")
    }

    @Test("a marathon has a bar a mile, a time on the fastest and a number here and there")
    func marathon() {
        let sky = sky(run((0..<26).map { 600 - Double($0) }))
        #expect(sky.bars.count == 26)
        #expect(sky.bars.compactMap(\.top) == ["9:35"])
        #expect(sky.bars.compactMap(\.label).count <= 8)
    }
}
