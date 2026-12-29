import Contracts
import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("What the sky over one run says")
struct CardioSkyTests {
    private let now = CardioSamples.now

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

    private func sky(_ run: RunSummary) -> CardioSky {
        CardioSky(run, unit: .mi, now: now)
    }

    @Test("a run is a flag a mile, taller the faster, with the fastest gold")
    func miles() {
        let sky = sky(run([568, 564, 560, 559, 545], last: (0.7, 387)))
        #expect(sky.number == "5.7" && sky.note == "53:00 · Sunday, Dec 20")
        #expect(sky.miles.map(\.top) == ["9:28", "9:24", "9:20", "9:19", "9:05", "9:13"])
        #expect(sky.miles.map(\.label) == ["1", "2", "3", "4", "5", "5.7"])
        #expect(sky.fastest == "4")
        #expect(sky.miles[0].share < sky.miles[1].share && sky.miles[4].share == 1)
        #expect(sky.caption == "A flag for each mile. Taller is faster.")
    }

    @Test("a quick last stretch never stands over the fastest mile, and a few steps are no split")
    func lastPiece() {
        let quick = sky(run([600, 590], last: (0.5, 200)))
        #expect(quick.fastest == "1")
        #expect((quick.miles.last?.share ?? 1) < 1)
        #expect(sky(run([600, 590], last: (0.05, 30))).miles.count == 2)
    }

    @Test("one mile, a class or a ride has no flags")
    func alone() {
        #expect(sky(run([600])).miles.isEmpty)
        let spin = sky(.piece("spin-bike", "2026-12-22", minutes: 40))
        #expect(spin.number == "40" && spin.unit == "min" && spin.note == "Tuesday, Dec 22")
        #expect(spin.miles.isEmpty && spin.fastest == nil)
    }

    @Test("a marathon has a flag a mile, a time on the fastest and a number here and there")
    func marathon() {
        let sky = sky(run((0..<26).map { 600 - Double($0) }))
        #expect(sky.miles.count == 26)
        #expect(sky.miles.compactMap(\.top) == ["9:35"])
        #expect(sky.miles.compactMap(\.label).count <= 8)
    }
}
