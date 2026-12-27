import Foundation
import Testing

@testable import Logging
@testable import Training

@Suite("Live run reading")
struct LiveRunReadingTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func reading(_ track: RunTrack, at second: Double) -> LiveRunReading {
        LiveRunReading(
            track: track, at: start.addingTimeInterval(second), unit: .mi, zones: HeartZones(maxBpm: 190))
    }

    @Test("a treadmill's average speed waits for steps enough to say, then shows")
    func settles() {
        var track = RunTrack(startedAt: start, unitMetres: RunUnit.mi.metres, stride: StepStride(walking: true))
        track.apply(.steps(total: 8, phoneMetres: 5, at: start.addingTimeInterval(8)))
        let early = reading(track, at: 12)
        #expect(early.avgSpeed == nil && early.speedText(early.avgSpeed) == "–.–")
        for second in 2...9 {
            track.apply(
                .steps(
                    total: second * 15, phoneMetres: Double(second) * 10.7,
                    at: start.addingTimeInterval(Double(second) * 8)))
        }
        let later = reading(track, at: 76)
        #expect(later.speedText(later.avgSpeed) == "3.0")
    }
}
