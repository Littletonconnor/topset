import Foundation
import Testing

@testable import Training

@Suite("Run tracking from steps")
struct RunTrackStepsTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    func at(_ second: Double) -> Date { start.addingTimeInterval(second) }

    func learned(_ metresPerStep: Double) -> StepStride {
        var stride = StepStride(walking: true)
        stride.learn(Array(repeating: .init(stepsPerMinute: 110, metresPerStep: metresPerStep), count: 10))
        return stride
    }

    @Test("on a treadmill, steps times the learned stride are the distance")
    func treadmill() {
        var track = RunTrack(startedAt: start, unitMetres: 1609.344, stride: learned(0.8))
        track.add(steps: 0, phoneMetres: nil, at: at(0))
        for index in 1...10 { track.add(steps: index * 55, phoneMetres: nil, at: at(Double(index) * 30)) }
        #expect(track.steps == 550)
        #expect(abs(track.metres - 440) < 0.001)
        #expect(track.recentPace(at: at(300)) != nil)
    }

    @Test("before a stride is learned, the phone's own distance counts")
    func phoneDistance() {
        var track = RunTrack(startedAt: start, unitMetres: 1000, stride: StepStride(walking: true))
        track.add(steps: 0, phoneMetres: 0, at: at(0))
        track.add(steps: 100, phoneMetres: 70, at: at(60))
        #expect(track.metres == 70)
    }

    @Test("steps taken while paused add nothing")
    func paused() {
        var track = RunTrack(startedAt: start, unitMetres: 1000, stride: learned(1))
        track.add(steps: 0, phoneMetres: nil, at: at(0))
        track.add(steps: 50, phoneMetres: nil, at: at(30))
        track.pause(at: at(30))
        track.add(steps: 150, phoneMetres: nil, at: at(90))
        track.resume(at: at(120))
        track.add(steps: 200, phoneMetres: nil, at: at(150))
        #expect(track.steps == 100)
        #expect(track.metres == 100)
    }

    @Test("a quiet treadmill means the phone is off the lifter")
    func quiet() {
        var track = RunTrack(startedAt: start, unitMetres: 1000, stride: learned(1))
        #expect(!track.stepsQuiet(at: at(20)))
        #expect(track.stepsQuiet(at: at(40)))
        track.add(steps: 0, phoneMetres: nil, at: at(40))
        track.add(steps: 30, phoneMetres: nil, at: at(50))
        #expect(!track.stepsQuiet(at: at(60)))
        #expect(!RunTrack(startedAt: start, unitMetres: 1000).stepsQuiet(at: at(60)))
    }

    @Test("outside, 30 seconds of steps with GPS become a stretch to learn from")
    func stretches() {
        var track = RunTrack(startedAt: start, unitMetres: 1000)
        track.add(steps: 0, phoneMetres: nil, at: at(0))
        // 0.001 degree north every 10 s, about 111 m; 140 steps each.
        for index in 0...3 {
            track.add(
                RunTrack.Fix(
                    at: at(Double(index) * 10), latitude: 40 + Double(index) * 0.001, longitude: -74, accuracy: 5))
            if index > 0 { track.add(steps: index * 140, phoneMetres: nil, at: at(Double(index) * 10)) }
        }
        #expect(track.stretches.count == 1)
        let stretch = track.stretches.first
        #expect(stretch.map { abs($0.stepsPerMinute - 840) < 0.001 } == true)
        #expect(stretch.map { abs($0.metresPerStep - 0.794) < 0.01 } == true)
    }

    @Test("seconds into the mile you're on")
    func splitSeconds() {
        var track = RunTrack(startedAt: start, unitMetres: 100, stride: learned(1))
        track.add(steps: 0, phoneMetres: nil, at: at(0))
        track.add(steps: 100, phoneMetres: nil, at: at(50))
        #expect(track.wholeSplits == 1)
        #expect(track.splitSeconds(at: at(70)) == 20)
    }
}

@Suite("Steps before the first pedometer reading")
struct RunTrackFirstStepsTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("the first reading's steps count: totals run from the start")
    func firstReading() {
        var stride = StepStride(walking: true)
        stride.learn(Array(repeating: .init(stepsPerMinute: 110, metresPerStep: 0.8), count: 10))
        var track = RunTrack(startedAt: start, unitMetres: 1609.344, stride: stride)
        track.add(steps: 20, phoneMetres: nil, at: start.addingTimeInterval(12))
        #expect(track.steps == 20)
        #expect(abs(track.metres - 16) < 0.001)
    }
}
