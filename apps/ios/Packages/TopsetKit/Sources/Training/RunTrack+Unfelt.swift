import Foundation

/// Treadmill readings gathered until they cover long enough to tell walking
/// from steps the phone missed: a few seconds of steps say too little.
struct StepBunch: Sendable {
    /// Moving seconds where it begins and where it has got to.
    var from: Double
    var to: Double
    var steps = 0
    var metres = 0.0

    var seconds: Double { to - from }
    var cadence: Double { seconds > 0 ? Double(steps) / seconds * 60 : 0 }
}

// A phone held against a handrail, or still being put away, feels only some of
// the steps. That time is measured at the belt's pace, not as slow walking.
extension RunTrack {
    /// Slower than anyone walks a moving belt, over readings that keep arriving.
    static let fewestFelt = 50.0
    /// The most of the time before the first steps taken to be on the moving belt.
    static let longestOpening = 60.0
    /// The average speed waits this long at most for steps enough to say.
    static let settlesWithin = 60.0

    /// On a treadmill, too few steps felt yet to say how fast it goes.
    public func settling(at date: Date) -> Bool {
        stride != nil && belt.pace.speed == nil && seconds(at: date) < Self.settlesWithin
    }

    /// Adds a reading that came soon after the last one, and judges the bunch once it is long enough.
    mutating func gather(steps taken: Int, metres ground: Double, from: Double, to now: Double) {
        // A pause or a typed distance came between: start again.
        if belt.bunch?.to != from { belt.bunch = nil }
        var bunch = belt.bunch ?? StepBunch(from: from, to: from)
        bunch.to = now
        bunch.steps += taken
        bunch.metres += ground
        belt.bunch = bunch
        if bunch.seconds >= Self.gapAfter { closeBunch() }
    }

    /// Steps at a walking cadence say how fast the belt goes; fewer leave the time owed.
    mutating func closeBunch() {
        guard let bunch = belt.bunch else { return }
        belt.bunch = nil
        if bunch.cadence < min(belt.pace.fewestSteps, Self.fewestFelt) {
            belt.owed.append(bunch.from...bunch.to)
        } else {
            feel(steps: bunch.steps, metres: bunch.metres, seconds: bunch.seconds)
        }
    }

    /// Steps the phone felt without a gap: they set the belt's pace.
    mutating func feel(steps taken: Int, metres ground: Double, seconds span: Double) {
        belt.pace.add(steps: taken, metres: ground, seconds: span)
        belt.felt.steps += taken
        belt.felt.seconds += span
        belt.felt.metres += ground
    }

    /// Once the belt's pace is known, brings the time owed up to it, where it
    /// happened, so the mile time now doesn't jump. Ground is never taken away.
    mutating func settleOwed() {
        guard let speed = belt.pace.speed, !belt.owed.isEmpty else { return }
        for owed in belt.owed {
            let most = owed.lowerBound == 0 ? Self.longestOpening : Self.longestGap
            let due = speed * min(owed.upperBound - owed.lowerBound, most)
            let inside = { (sample: RunSplitter.Distance) in
                sample.start >= owed.lowerBound && sample.end <= owed.upperBound
            }
            let has = samples.filter(inside).reduce(0) { $0 + $1.metres }
            guard has > 0, due > has else { continue }
            remeasure { inside($0) ? $0.metres * due / has : $0.metres }
        }
        belt.owed = []
    }
}
