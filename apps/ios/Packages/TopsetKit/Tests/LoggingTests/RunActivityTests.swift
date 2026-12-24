import Activities
import Foundation
import Testing

@testable import Logging
@testable import Training

@Suite("Run activity state")
struct RunActivityTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func at(_ second: Double) -> Date { start.addingTimeInterval(second) }

    /// A treadmill mile in ten minutes, a reading every ten seconds.
    private func track() -> RunTrack {
        var track = RunTrack(startedAt: start, unitMetres: RunUnit.mi.metres, stride: StepStride(walking: false))
        for step in 1...60 {
            track.apply(
                .steps(
                    total: step * 28, phoneMetres: Double(step) * RunUnit.mi.metres / 60, at: at(Double(step) * 10)))
        }
        return track
    }

    @Test("it shows the live screen's distance and mile time, and a clock the system can run")
    func running() {
        let state = RunActivity.state(of: track(), activity: .treadmillRun, at: at(601), unit: .mi)
        #expect(state.distance == "1.00")
        #expect(state.pace == "10:00")
        #expect(state.clockStart == start)
        #expect(!state.isPaused && state.bpm == nil)
    }

    @Test("paused, the clock stops at the moving time")
    func paused() {
        var track = track()
        track.apply(.pause(at(605)))
        #expect(RunActivity.state(of: track, activity: .treadmillRun, at: at(900), unit: .mi).pausedAt == "10:05")
        track.apply(.resume(at(900)))
        #expect(RunActivity.state(of: track, activity: .treadmillRun, at: at(901), unit: .mi).clockStart == at(295))
    }

    @Test("a class shows its heart rate and no distance or mile time")
    func spinClass() {
        var track = RunTrack(startedAt: start, unitMetres: RunUnit.mi.metres)
        track.apply(.beat(bpm: 148, at: at(590)))
        let state = RunActivity.state(of: track, activity: .spinClass, at: at(601), unit: .mi)
        #expect(state.distance == nil && state.pace == nil)
        #expect(state.bpm == 148)
    }

    @Test("a heart rate over a minute old is left out")
    func oldHeart() {
        var track = track()
        track.apply(.beat(bpm: 148, at: at(590)))
        #expect(RunActivity.state(of: track, activity: .treadmillRun, at: at(640), unit: .mi).bpm == 148)
        #expect(RunActivity.state(of: track, activity: .treadmillRun, at: at(660), unit: .mi).bpm == nil)
    }
}
