import Foundation

/// A pedometer reading: its running total of steps, when, and the GPS
/// distance the track had then.
struct StepMark: Sendable {
    var steps: Int
    /// Moving seconds since the start.
    var at: Double
    /// The phone's own distance for its total, when it gives one.
    var phoneMetres: Double?
    var trackMetres: Double
}

/// Steps, seconds and GPS metres since the last outdoor stretch was kept.
struct StepWindow: Sendable {
    var steps = 0
    var seconds = 0.0
    var metres = 0.0
}

// Steps: on a treadmill they are the distance; outside they teach the stride.
extension RunTrack {
    /// No steps for this long, while moving on a treadmill: the phone isn't on the lifter.
    static let quietAfter = 30.0

    /// Adds a pedometer reading: `total` steps since the start, and the phone's
    /// own distance for them when it has one. Steps taken while paused count
    /// for nothing.
    public mutating func add(steps total: Int, phoneMetres: Double?, at date: Date) {
        guard date >= startedAt else { return }
        let now = StepMark(steps: total, at: offset(date), phoneMetres: phoneMetres, trackMetres: metres)
        // Totals count from the start, so the first reading's steps count too.
        let last = lastStep ?? StepMark(steps: 0, at: 0, phoneMetres: 0, trackMetres: 0)
        guard !isPaused else {
            lastStep = now
            return
        }
        let taken = total - last.steps
        let span = now.at - last.at
        guard taken > 0, span > 0 else {
            lastStep = now
            return
        }
        steps += taken
        lastStepAt = date
        let cadence = Double(taken) / span * 60
        if let stride {
            let ground = stepMetres(taken, cadence, stride, phone: phoneGain(last, now))
            add(RunSplitter.Distance(start: last.at, end: now.at, metres: ground))
            lastStep = StepMark(steps: total, at: now.at, phoneMetres: phoneMetres, trackMetres: metres)
        } else if skipsStretch {
            skipsStretch = false
            window = StepWindow()
            lastStep = now
        } else {
            learnStretch(taken: taken, span: span, metres: metres - last.trackMetres, at: date)
            lastStep = now
        }
    }

    /// The phone's own distance until the lifter's stride is learned outdoors,
    /// then the learned stride at this cadence.
    private func stepMetres(_ taken: Int, _ cadence: Double, _ stride: StepStride, phone: Double?) -> Double {
        if !stride.isLearned, let phone { return phone }
        return Double(taken) * stride.metresPerStep(at: cadence)
    }

    /// The phone's own distance between two readings, when it gave one.
    private func phoneGain(_ last: StepMark, _ now: StepMark) -> Double? {
        guard let before = last.phoneMetres, let after = now.phoneMetres, after > before else { return nil }
        return after - before
    }

    /// Outside, keeps each 30 seconds of steps with good GPS as a stretch.
    private mutating func learnStretch(taken: Int, span: Double, metres: Double, at date: Date) {
        window.steps += taken
        window.seconds += span
        window.metres += metres
        guard window.seconds >= StepStride.stretchSeconds else { return }
        if window.steps >= 20, window.metres > 0, !weakSignal(at: date) {
            stretches.append(
                StepStride.Stretch(
                    stepsPerMinute: Double(window.steps) / window.seconds * 60,
                    metresPerStep: window.metres / Double(window.steps)))
        }
        window = StepWindow()
    }

    /// On a treadmill, no steps for a while: the phone is likely off the lifter.
    public func stepsQuiet(at date: Date) -> Bool {
        guard stride != nil, !isPaused else { return false }
        return date.timeIntervalSince(lastStepAt ?? startedAt) > Self.quietAfter
    }
}
