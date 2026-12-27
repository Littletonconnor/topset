import Foundation
import Store
import Training

// A treadmill's own distance, and the clock that carries it over gaps in the steps.
extension RunTracker {
    /// The treadmill's display says `metres` in the middle of the run.
    public func setDistance(_ metres: Double) {
        record(.display(metres: metres, at: .now))
        Diagnostics.note("treadmill distance set", area: "health", ["paused": .bool(track.isPaused)])
    }

    /// The treadmill goes `speed` metres a second, off its display: the distance follows it without steps.
    public func setSpeed(_ speed: Double) {
        record(.speed(speed, at: .now))
        Diagnostics.note("treadmill speed set", area: "health", ["paused": .bool(track.isPaused)])
    }

    /// The treadmill's display said `metres` at the end: the stride moves toward what that makes each step.
    public func correct(to metres: Double) {
        learn(track.treadmillStretch(for: metres))
    }

    /// The treadmill's own distance is worth five minutes outside, so one is
    /// enough to measure the next run by.
    func learn(_ stretch: StepStride.Stretch?) {
        guard let stretch else { return }
        StepCounter.learn(walking: activity.isWalk, [stretch], weight: StepStride.enoughWeight)
    }

    /// Moves a treadmill's distance on between steps. After time asleep the
    /// first turn waits, so steps the phone felt meanwhile arrive before the gap is filled.
    func tick() {
        ticking = Task { [weak self] in
            var last = Date.now
            while !Task.isCancelled {
                // Sleep fails only when the run ends.
                try? await Task.sleep(for: .seconds(Self.tickEvery))
                guard let self, !Task.isCancelled else { return }
                let now = Date.now
                if now.timeIntervalSince(last) < Self.tickEvery * 3 { self.record(.tick(now)) }
                last = now
            }
        }
    }

    private static let tickEvery = 5.0
}
