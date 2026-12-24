import Foundation
import Testing

@testable import Training

@Suite("The live run's map")
struct RunTrackMapTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    let metresPerDegree = 111_195.0

    /// A fix `north` metres up from the start.
    func fix(_ second: Double, north: Double) -> RunTrack.Fix {
        RunTrack.Fix(
            at: start.addingTimeInterval(second), latitude: 40 + north / metresPerDegree, longitude: -74, accuracy: 5)
    }

    func track(metres: Double) -> RunTrack {
        var track = RunTrack(startedAt: start, unitMetres: 1609.344)
        for step in 0...Int(metres / 5) { track.add(fix(Double(step) * 3, north: Double(step) * 5)) }
        return track
    }

    func height(_ frame: RunMapFrame) -> Double { (frame.north - frame.south) * metresPerDegree }

    @Test("there is nothing to frame before the first fix")
    func empty() {
        #expect(RunTrack(startedAt: start, unitMetres: 1000).mapFrame(keeping: nil) == nil)
    }

    @Test("a short walk fills most of a close map")
    func short() throws {
        // 0.09 mi, the walk whose line hid under the dots.
        let frame = try #require(track(metres: 145).mapFrame(keeping: nil))
        #expect(height(frame).rounded() == 250)
        let width = (frame.east - frame.west) * metresPerDegree * cos(40 * .pi / 180)
        #expect(abs(width - 250) < 1)
    }

    @Test("a long run is framed whole, with room around it")
    func long() throws {
        let frame = try #require(track(metres: 5000).mapFrame(keeping: nil))
        #expect(height(frame).rounded() == 7000)
        #expect(frame.south < 40)
    }

    @Test("the map holds still while the route fits, then moves out")
    func holdsStill() throws {
        let first = try #require(track(metres: 145).mapFrame(keeping: nil))
        #expect(track(metres: 160).mapFrame(keeping: first) == first)
        let later = try #require(track(metres: 400).mapFrame(keeping: first))
        #expect(height(later) > height(first))
    }

    @Test("a bad first fix the others replaced is neither drawn nor framed")
    func badFirstFix() throws {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        track.add(fix(0, north: 3000))
        for step in 1...20 { track.add(fix(Double(step) * 3, north: Double(step) * 5)) }
        #expect(track.route.count == 2)
        #expect(track.mapLines.count == 1)
        #expect(height(try #require(track.mapFrame(keeping: nil))).rounded() == 250)
    }

    @Test("the frame covers every line, before and after a pause")
    func afterPause() throws {
        var track = track(metres: 1000)
        track.pause(at: start.addingTimeInterval(700))
        track.resume(at: start.addingTimeInterval(800))
        track.add(fix(801, north: 2000))
        track.add(fix(804, north: 2005))
        let frame = try #require(track.mapFrame(keeping: nil))
        #expect(height(frame).rounded() == (2005 * 1.4).rounded())
    }

    @Test("framing a long run costs a frame nothing")
    func fast() throws {
        // Hours of fixes, read on the main thread with each new one: the 8 ms a frame has.
        let track = track(metres: 100_000)
        let clock = ContinuousClock()
        let times = (0..<50).map { _ in
            clock.measure { for _ in 0..<100 { _ = track.mapFrame(keeping: nil) } }
        }
        #expect(try #require(times.min()) < .milliseconds(1))
    }
}
