import Foundation
import Testing

@testable import Training

@Suite("Run tracking")
struct RunTrackTests {
    typealias Fix = RunTrack.Fix
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    /// About 111 m of latitude per 0.001 degree.
    let step = 0.001

    func fix(_ second: Double, _ north: Int, accuracy: Double = 5, altitude: Double? = nil) -> Fix {
        Fix(
            at: start.addingTimeInterval(second), latitude: 40 + Double(north) * step, longitude: -74,
            accuracy: accuracy, altitude: altitude)
    }

    @Test("fixes add up to the distance between them")
    func distance() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        for index in 0...10 { track.add(fix(Double(index) * 30, index)) }
        #expect((track.metres / 10).rounded() == 111)
        #expect(track.samples.count == 10)
    }

    @Test("unsure fixes and impossible jumps are left out")
    func badFixes() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        track.add(fix(0, 0))
        track.add(fix(30, 1, accuracy: 80))
        track.add(fix(31, 5))
        track.add(fix(32, 0, accuracy: -1))
        #expect(track.metres == 0)
        track.add(fix(60, 1))
        #expect(track.metres > 100)
    }

    @Test("a bad first fix gives way to the good ones after it")
    func badFirstFix() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        track.add(fix(0, 40))
        for index in 1...10 { track.add(fix(Double(index) * 30, index)) }
        // Three good fixes are dropped as jumps from the bad one, then the third
        // takes its place, and the seven after it count.
        #expect((track.metres / 10).rounded() == 78)
    }

    @Test("a pause takes its time out and starts a new line")
    func pause() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        track.add(fix(0, 0))
        track.add(fix(30, 1))
        track.pause(at: start.addingTimeInterval(60))
        track.add(fix(90, 5))
        #expect(track.seconds(at: start.addingTimeInterval(500)) == 60)
        track.resume(at: start.addingTimeInterval(160))
        track.add(fix(170, 0))
        track.add(fix(200, 1))
        #expect((track.metres / 10).rounded() == 22)
        #expect(track.seconds(at: start.addingTimeInterval(200)) == 100)
        #expect(track.samples.last?.end == 100)
    }

    @Test("heart rate is kept by moving time and averaged")
    func heartRate() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        track.add(bpm: 140, at: start.addingTimeInterval(10))
        track.add(bpm: 160, at: start.addingTimeInterval(20))
        track.add(bpm: 400, at: start.addingTimeInterval(25))
        #expect(track.avgBpm == 150)
        #expect(track.maxBpm == 160)
        #expect(track.latestBpm(at: start.addingTimeInterval(30))?.bpm == 160)
    }

    @Test("climb counts rises past the noise, not wobble")
    func climb() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        for (index, altitude) in [10.0, 11, 10, 12, 15, 14, 20].enumerated() {
            track.add(fix(Double(index) * 30, index, altitude: altitude))
        }
        #expect(track.climb == 11)
    }

    @Test("the last whole split is kept as fixes arrive, matching the splits")
    func lastSplit() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        for index in 0...5 { track.add(fix(Double(index) * 30, index)) }
        #expect(track.lastSplitSeconds == nil)
        for index in 6...40 { track.add(fix(Double(index) * 30 + Double(index * index) / 10, index)) }
        let whole = track.splits(unitMetres: 1000).filter { $0.metres >= 990 }
        #expect(whole.count >= 3)
        #expect(track.lastSplitSeconds == whole.last?.seconds)
    }

    @Test("a long run keeps reading the last split without recounting")
    func longRun() throws {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        for index in 0...20_000 { track.add(fix(Double(index) * 30, index % 2 == 0 ? 0 : 1)) }
        let clock = ContinuousClock()
        let times = (0..<5).map { _ in
            clock.measure { for _ in 0..<1000 { _ = track.lastSplitSeconds } }
        }
        #expect(try #require(times.min()) < .milliseconds(5))
        #expect(track.lastSplitSeconds == 270)
    }

    @Test("mile time now reads the last 30 seconds, not the whole run")
    func recentPace() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        // 111 m every 30 s for 5 minutes, then 111 m every 15 s.
        for index in 0...10 { track.add(fix(Double(index) * 30, index)) }
        for index in 1...4 { track.add(fix(300 + Double(index) * 15, 10 + index)) }
        let now = start.addingTimeInterval(360)
        let recent = track.recentPace(at: now) ?? 0
        #expect((recent / 10).rounded() == 13)  // about 135 s per km; the whole run is about 245
        #expect(track.recentPace(at: start.addingTimeInterval(10)) == nil)
    }

    @Test("mile time now and the averages hold still between bursts of distance")
    func steadyBetweenBursts() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        for index in 0...4 { track.add(fix(Double(index) * 30, index)) }
        let first = track.recentPace(at: start.addingTimeInterval(121))
        #expect(first != nil)
        #expect(track.recentPace(at: start.addingTimeInterval(140)) == first)
        let moved = track.moved(by: start.addingTimeInterval(140))
        #expect(moved.seconds == 120)
        #expect(moved.metres == track.metres)
        // A distance that arrives later doesn't count at an earlier moment.
        track.add(fix(150, 6))
        #expect(track.recentPace(at: start.addingTimeInterval(140)) == first)
        #expect(track.moved(by: start.addingTimeInterval(140)).seconds == 120)
        #expect(track.moved(by: start.addingTimeInterval(150)).seconds == 150)
    }

    @Test("standing still has no mile time now")
    func standingStill() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        for index in 0...4 { track.add(fix(Double(index) * 30, index)) }
        for second in stride(from: 130.0, through: 200, by: 10) { track.add(fix(second, 4)) }
        #expect(track.recentPace(at: start.addingTimeInterval(200)) == nil)
    }

    @Test("no good fix for 10 seconds is a weak signal, but not while paused")
    func weakSignal() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        track.add(fix(0, 0))
        track.add(fix(5, 0, accuracy: 80))
        #expect(!track.weakSignal(at: start.addingTimeInterval(8)))
        #expect(track.weakSignal(at: start.addingTimeInterval(12)))
        track.pause(at: start.addingTimeInterval(12))
        #expect(!track.weakSignal(at: start.addingTimeInterval(40)))
    }

    @Test("the route keeps a line per stretch between pauses")
    func route() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        for index in 0...3 { track.add(fix(Double(index) * 30, index)) }
        track.pause(at: start.addingTimeInterval(100))
        track.resume(at: start.addingTimeInterval(200))
        for index in 0...2 { track.add(fix(210 + Double(index) * 30, index)) }
        #expect(track.route.map(\.count) == [4, 3])
    }

    @Test("the mile you're on fills as you go")
    func splitProgress() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        for index in 0...12 { track.add(fix(Double(index) * 30, index)) }
        #expect(track.wholeSplits == 1)
        #expect((track.splitProgress * 10).rounded() == 3)
    }
}

extension RunTrackTests {
    @Test("a bike may go faster than a runner")
    func rideSpeed() {
        // 100 m apart, five seconds each: 20 m/s down a hill.
        var ride = RunTrack(
            startedAt: start, unitMetres: 1000, fastestSpeed: CardioActivity.outdoorRide.fastestSpeed)
        var run = RunTrack(startedAt: start, unitMetres: 1000)
        for index in 0...2 {
            ride.add(fix(Double(index) * 5, index))
            run.add(fix(Double(index) * 5, index))
        }
        #expect(ride.metres > 150 && run.metres == 0)
    }
}
