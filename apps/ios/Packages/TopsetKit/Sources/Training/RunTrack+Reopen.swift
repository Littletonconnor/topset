import Foundation

// Coming back to a run or walk after the app closed in the middle of it.
extension RunTrack {
    /// Away no longer than this, the lifter is taken to have kept going.
    static let shortAway = 300.0
    /// Steps a minute over a longer time away that mean they kept going.
    static let movingCadence = 40.0

    /// Whether the clock keeps running for the time the app was closed, or
    /// the run comes back paused where it was last tracked: a phone opened
    /// hours after the run ended must not add those hours to it.
    public static func keptGoing(away seconds: Double, steps: Int?) -> Bool {
        guard seconds > shortAway else { return true }
        guard let steps else { return false }
        return Double(steps) / seconds * 60 >= movingCadence
    }

    /// Fills the time the app was closed. Outside, `metres` is the ground the
    /// lifter's steps covered and the next fix starts a new line; with nil the
    /// next fix joins straight on from the last one. A treadmill needs neither:
    /// the pedometer's next total already holds those steps.
    mutating func reopen(metres: Double?, at date: Date) {
        guard !isPaused, stride == nil else { return }
        // Those steps were measured by the stride or a straight line, so they can't teach it.
        skipsStretch = true
        guard let metres else { return }
        let from = samples.last?.end ?? 0
        let now = offset(date)
        if metres > 0, now > from {
            add(RunSplitter.Distance(start: from, end: now, metres: metres))
        }
        startNewLine(after: date)
    }
}
