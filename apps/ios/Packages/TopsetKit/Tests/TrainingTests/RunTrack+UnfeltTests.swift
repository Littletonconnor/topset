import Foundation
import Testing

@testable import Training

@Suite("Treadmill steps the phone barely feels")
struct RunTrackUnfeltTests {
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

    @Test("a phone that feels few steps in the first minute still reads the belt's speed once it feels them")
    func slowStart() {
        // 41 steps by 59 seconds, as a phone on a 3 mph treadmill counted.
        var track = track()
        for second in stride(from: 5, through: 55, by: 5) {
            track.apply(.steps(total: second * 41 / 59, phoneMetres: nil, at: at(Double(second))))
            track.apply(.tick(at(Double(second) + 0.5)))
        }
        #expect(track.settling(at: at(59)))
        for second in stride(from: 60, through: 120, by: 5) {
            let total = 41 + Double(second - 60) * 1.9
            track.apply(.steps(total: Int(total), phoneMetres: nil, at: at(Double(second))))
        }
        #expect(!track.settling(at: at(120)))
        #expect(isNear(track.metres, speed * 120, within: 0.06), "\(track.metres)")
        // The missing ground goes where it happened, so the mile time now stays the belt's.
        #expect(track.recentPace(at: at(120)).map { isNear($0, 1609.344 / speed, within: 0.03) } == true)
    }

    @Test("a late first step fills at most a minute, and typing the distance leaves nothing to fill")
    func opening() {
        var late = track()
        late.apply(.steps(total: 10, phoneMetres: nil, at: at(200)))
        var typed = late
        walk(&late, 200...260, total: 10)
        #expect(isNear(late.metres, speed * 120), "\(late.metres)")
        typed.apply(.display(metres: 50, at: at(200)))
        walk(&typed, 200...260, total: 10)
        #expect(typed.metres < 50 + speed * 65, "\(typed.metres)")
    }

    @Test("a hand on the rail that hides most steps later on loses no distance")
    func handrail() {
        var track = track()
        var total = walk(&track, 0...120)
        for second in stride(from: 125, through: 240, by: 5) {
            total += 3
            track.apply(.steps(total: Int(total), phoneMetres: nil, at: at(Double(second))))
        }
        #expect(isNear(track.metres, speed * 240), "\(track.metres)")
    }

    @Test("the average waits a minute at most, and never outside")
    func settling() {
        #expect(track().settling(at: at(30)) && !track().settling(at: at(60)))
        #expect(!RunTrack(startedAt: start, unitMetres: 1609.344).settling(at: at(30)))
        var typed = track()
        typed.apply(.display(metres: 30, at: at(25)))
        #expect(!typed.settling(at: at(30)))
    }
}
