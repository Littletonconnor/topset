import Foundation
import Testing

@testable import Training

@Suite("Treadmill speed set by the lifter")
struct RunTrackBeltSpeedTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    /// 3 mph.
    let speed = 1.341_12

    func at(_ second: Double) -> Date { start.addingTimeInterval(second) }

    func track() -> RunTrack {
        RunTrack(startedAt: start, unitMetres: 1609.344, stride: StepStride(walking: true))
    }

    func isNear(_ value: Double, _ expected: Double) -> Bool { abs(value - expected) < 0.01 }

    func tick(_ track: inout RunTrack, to seconds: Double, from: Double) {
        for second in Swift.stride(from: from + 5, through: seconds, by: 5) { track.apply(.tick(at(second))) }
    }

    @Test("a phone resting on the treadmill reads the speed set, from the start and with no steps")
    func resting() {
        var track = track()
        track.apply(.steps(total: 41, phoneMetres: 26, at: at(55)))
        track.apply(.speed(speed, at: at(60)))
        #expect(isNear(track.metres, speed * 60))
        tick(&track, to: 1200, from: 60)
        #expect(isNear(track.metres, 1609.344), "\(track.metres)")
        #expect(track.splitsDone == 1 && !track.stepsQuiet(at: at(1200)) && !track.settling(at: at(61)))
        #expect(track.recentPace(at: at(1200)).map { isNear($0, 1200) } == true)
        #expect(track.treadmillStretch(for: 1700) == nil)
    }

    @Test("steps felt after the speed is set are counted, and add no ground of their own")
    func stepsToo() {
        var track = track()
        track.apply(.speed(speed, at: at(10)))
        track.apply(.steps(total: 60, phoneMetres: 90, at: at(40)))
        tick(&track, to: 60, from: 10)
        #expect(track.steps == 60 && isNear(track.metres, speed * 60))
    }

    @Test("a new speed counts from when it is set, and a pause covers no ground")
    func changes() {
        var track = track()
        track.apply(.speed(1, at: at(0)))
        track.apply(.speed(2, at: at(102)))
        #expect(isNear(track.metres, 102))
        track.apply(.pause(at(203)))
        #expect(isNear(track.metres, 102 + 202))
        track.apply(.tick(at(400)))
        track.apply(.resume(at(500)))
        track.apply(.tick(at(510)))
        #expect(isNear(track.metres, 102 + 202 + 20))
    }

    @Test("a speed set while paused starts when the walk does")
    func whilePaused() {
        var track = track()
        track.apply(.pause(at(20)))
        track.apply(.speed(1, at: at(90)))
        #expect(isNear(track.metres, 20))
        track.apply(.resume(at(100)))
        track.apply(.tick(at(110)))
        #expect(isNear(track.metres, 30))
    }

    @Test("ground the steps measured well is kept; the time since the last step goes at the speed set")
    func putDown() {
        var track = track()
        for second in Swift.stride(from: 5, through: 100, by: 5) {
            track.apply(.steps(total: second * 2, phoneMetres: Double(second) * 1.2, at: at(Double(second))))
        }
        #expect(isNear(track.metres, 120))
        track.apply(.speed(2, at: at(108)))
        #expect(isNear(track.metres, 136), "\(track.metres)")
    }

    @Test("a distance typed later keeps the speed")
    func typedDistance() {
        var track = track()
        track.apply(.speed(1, at: at(0)))
        track.apply(.display(metres: 150, at: at(100)))
        track.apply(.tick(at(110)))
        #expect(isNear(track.metres, 160), "\(track.metres)")
    }

    @Test("a distance typed while paused counts from where the walk stopped")
    func typedPaused() {
        var track = track()
        track.apply(.pause(at(100)))
        track.apply(.display(metres: 100, at: at(400)))
        track.apply(.resume(at(500)))
        tick(&track, to: 560, from: 500)
        #expect(isNear(track.metres, 160), "\(track.metres)")
    }

    @Test("outside, or faster than anyone runs, a speed changes nothing")
    func refused() {
        var outside = RunTrack(startedAt: start, unitMetres: 1609.344)
        outside.apply(.speed(1, at: at(60)))
        var wild = track()
        wild.apply(.speed(40, at: at(60)))
        #expect(outside.metres == 0 && wild.metres == 0 && wild.beltSpeed == nil)
    }
}
