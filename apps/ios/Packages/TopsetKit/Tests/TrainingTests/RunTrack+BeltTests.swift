import Foundation
import Testing

@testable import Training

@Suite("Treadmill distance when steps drop out")
struct RunTrackBeltTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    /// 3 mph.
    let speed = 1.341

    func at(_ second: Double) -> Date { start.addingTimeInterval(second) }

    /// 114 steps a minute at a stride that makes them 3 mph.
    func track(stride metresPerStep: Double = 1.341 / 1.9) -> RunTrack {
        var stride = StepStride(walking: true)
        stride.learn(Array(repeating: .init(stepsPerMinute: 114, metresPerStep: metresPerStep), count: 10))
        return RunTrack(startedAt: start, unitMetres: 1609.344, stride: stride)
    }

    /// Walks through `span`, in seconds: a reading every 5 s where the phone feels
    /// steps, and the clock's tick every 5 s. Returns the pedometer's total.
    @discardableResult
    func walk(
        _ track: inout RunTrack, _ span: ClosedRange<Int>, total: Double = 0, felt: (Int) -> Bool = { _ in true }
    ) -> Double {
        var total = total
        for second in stride(from: span.lowerBound + 5, through: span.upperBound, by: 5) {
            if felt(second) {
                total += 9.5
                track.apply(.steps(total: Int(total), phoneMetres: nil, at: at(Double(second))))
            }
            track.apply(.tick(at(Double(second) + 0.5)))
        }
        return total
    }

    func isNear(_ value: Double, _ expected: Double, within share: Double = 0.02) -> Bool {
        abs(value - expected) <= expected * share
    }

    @Test("steps that drop out for a minute at a time lose no distance")
    func gaps() {
        var track = track()
        walk(&track, 0...678) { $0 < 275 || $0 % 120 < 50 }
        #expect(track.steps < 950)
        #expect(isNear(track.metres, speed * 678), "\(track.metres)")
        #expect(!track.stepsQuiet(at: at(678)))
    }

    @Test("the distance moves on during the gap, not only after it")
    func during() {
        var track = track()
        walk(&track, 0...180) { $0 <= 120 }
        #expect(isNear(track.metres, speed * 180), "\(track.metres)")
        #expect(track.recentPace(at: at(180)) != nil)
    }

    @Test("steps that arrive late replace the filled ground instead of adding to it")
    func late() {
        var track = track()
        let total = walk(&track, 0...120)
        walk(&track, 120...180) { _ in false }
        track.apply(.steps(total: Int(total + 114), phoneMetres: nil, at: at(181)))
        #expect(isNear(track.metres, speed * 181), "\(track.metres)")
    }

    @Test("without steps for five minutes the distance stops and says so; typing it starts it again")
    func steppedOff() {
        var track = track()
        walk(&track, 0...120)
        walk(&track, 120...900) { _ in false }
        #expect(isNear(track.metres, speed * 420), "\(track.metres)")
        #expect(track.stepsQuiet(at: at(900)))
        track.apply(.display(metres: 1200, at: at(900)))
        #expect(abs(track.metres - 1200) < 0.001 && !track.stepsQuiet(at: at(901)))
        #expect(track.treadmillStretch() == nil)
        walk(&track, 900...1300) { _ in false }
        #expect(isNear(track.metres, 1200 + 400 * 1200 / 900, within: 0.03), "\(track.metres)")
    }

    @Test("a phone that never felt a step goes on from the typed distance at its average")
    func neverFelt() {
        var track = track()
        walk(&track, 0...300) { _ in false }
        #expect(track.metres == 0 && track.stepsQuiet(at: at(300)))
        track.apply(.display(metres: 400, at: at(300)))
        walk(&track, 300...600) { _ in false }
        #expect(isNear(track.metres, 800), "\(track.metres)")
        #expect(track.treadmillStretch() == nil)
    }

    @Test("a typed distance corrects each step after it, and teaches the stride")
    func typed() throws {
        // The stride is 20% short of the belt.
        var track = track(stride: 1.341 / 1.9 * 0.8)
        let total = walk(&track, 0...600)
        #expect(isNear(track.metres, speed * 480))
        track.apply(.display(metres: speed * 600, at: at(600)))
        walk(&track, 600...1200, total: total)
        #expect(isNear(track.metres, speed * 1200), "\(track.metres)")
        let stretch = try #require(track.treadmillStretch())
        #expect(isNear(stretch.metresPerStep, 1.341 / 1.9))
        #expect(isNear(stretch.stepsPerMinute, 114))
    }

    @Test("steps the phone missed don't make each step look longer")
    func missedStepsTeachNothing() throws {
        var track = track()
        walk(&track, 0...600) { $0 < 200 || $0 % 120 < 50 }
        let stretch = try #require(track.treadmillStretch(for: speed * 600))
        #expect(isNear(stretch.metresPerStep, 1.341 / 1.9, within: 0.04), "\(stretch.metresPerStep)")
    }

    @Test("slowing down is not a gap: the distance follows the slower steps")
    func slower() {
        var track = track()
        var total = walk(&track, 0...120)
        let before = track.metres
        for second in stride(from: 125, through: 240, by: 5) {
            total += 5
            track.apply(.steps(total: Int(total), phoneMetres: nil, at: at(Double(second))))
            track.apply(.tick(at(Double(second) + 0.5)))
        }
        #expect(track.metres - before < speed * 120 * 0.6)
    }

    @Test("a pause covers no ground, with steps or without")
    func paused() {
        var track = track()
        walk(&track, 0...120)
        track.apply(.pause(at(121)))
        let before = track.metres
        walk(&track, 121...400) { _ in false }
        #expect(track.metres == before)
        track.apply(.resume(at(400)))
        track.apply(.tick(at(405)))
        #expect(track.metres == before)
    }

    @Test("a typed distance times the miles again")
    func splits() {
        var track = track()
        walk(&track, 0...1100)
        #expect(track.splitsDone == 0)
        track.apply(.display(metres: 1700, at: at(1100)))
        #expect(track.splitsDone == 1 && track.lastSplitSeconds.map { abs($0 - 1041) < 15 } == true)
        track.apply(.display(metres: 1500, at: at(1101)))
        #expect(track.splitsDone == 0 && track.lastSplitSeconds == nil)
    }
}
