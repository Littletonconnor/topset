import Foundation

/// A belt speed the lifter set, and the moving second its ground is counted up to.
struct BeltSpeed: Sendable {
    /// Metres a second.
    var speed: Double
    var until: Double
}

// A phone resting on the treadmill feels no steps. Its lifter sets the speed
// off the display instead, and the clock gives the distance.
extension RunTrack {
    /// The speed set, in metres a second; nil while steps measure the distance.
    public var beltSpeed: Double? { belt.set?.speed }

    /// The treadmill goes `speed` from `date` on. Set the first time, it also
    /// covers the time before that steps couldn't measure: all of it while the
    /// belt's pace was unknown, else only the time since the last step.
    mutating func setBelt(speed: Double, at date: Date) {
        guard stride != nil, speed > 0, speed <= fastest else { return }
        // Moving time, which stands still while paused.
        let now = seconds(at: date)
        if belt.set != nil {
            rollBelt(to: date)
        } else if belt.pace.speed == nil {
            clearGround()
            if now > 0 { add(RunSplitter.Distance(start: 0, end: now, metres: speed * now)) }
        } else {
            let from = lastStep?.at ?? 0
            addGround(speed * (now - from), from: from, to: now)
        }
        belt.set = BeltSpeed(speed: speed, until: now)
        belt.pace.set(speed: speed)
        belt.filled = 0
        belt.owed = []
        belt.bunch = nil
    }

    /// Counts the ground up to `date` at the speed set.
    mutating func rollBelt(to date: Date) {
        guard !isPaused, let set = belt.set else { return }
        let now = offset(date)
        guard now > set.until else { return }
        add(RunSplitter.Distance(start: set.until, end: now, metres: set.speed * (now - set.until)))
        belt.set?.until = now
    }
}
