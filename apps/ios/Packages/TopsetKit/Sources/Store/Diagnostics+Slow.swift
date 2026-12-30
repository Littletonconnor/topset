import Foundation

/// What was slow for a lifter. Every measurement is a log with its `ms`, and
/// one over its budget also says `slow`, so one search finds every slow moment
/// whatever it was. The first of each kind in a launch is raised as a warning.
extension Diagnostics {
    /// The screen stood still: nothing moved and no tap was heard.
    public struct Freeze: Sendable {
        /// A name from the code, such as a tab's; never what is on the screen.
        let screen: String
        let ms: Double
        /// How long the screen had been in use when it began, in milliseconds.
        let since: Double
        /// How much of it the main thread ran for, in milliseconds; the rest it waited.
        let worked: Double?

        /// The first freeze within this of a screen coming up is the screen opening; later ones are something on it.
        static let opening = 500.0

        public init(on screen: String, ms: Double, since: Double = 0, worked: Double? = nil) {
            self.screen = screen
            self.ms = ms
            self.since = since
            self.worked = worked
        }
    }

    /// Notes something the lifter waited for and how long it took, and raises
    /// it once per launch when it ran past its budget, so a slow
    /// phone shows up without anyone saying so. A wait timed in steps says which took longest.
    public static func timing(
        _ message: StaticString, area: StaticString, _ wait: Wait, _ attributes: [String: Value] = [:]
    ) {
        let isSlow = wait.ms - wait.system > wait.budget
        var measured = attributes
        measured["ms"] = .double(wait.ms)
        measured["slow"] = .bool(isSlow)
        for (name, ms) in wait.steps { measured["\(name)_ms"] = .double(ms) }
        note(message, area: area, measured)
        guard isSlow else { return }
        markSlow()
        let slow = Issue(area: "\(area)", kind: "Slow: \(message)", code: nil, isWarning: true)
        let longest = wait.steps.filter { wait.system == 0 || "\($0.key)" != "system" }
            .max { $0.value < $1.value }.map { "\($0.key)" }
        let now = ContinuousClock.now
        raise(slow, detail: longest, ms: wait.ms, during: (now - .milliseconds(max(0, wait.ms)))...now)
    }

    /// Notes that `screen` stood still, and raises it once per launch for each
    /// screen unless a timed wait that was being drawn already reported the same moment.
    /// - Parameter settle: how long it has to say so.
    public static func froze(
        _ freeze: Freeze, settle: Duration = .seconds(2), _ attributes: [String: Value] = [:]
    ) async {
        let ended = ContinuousClock.now
        let began = ended - .milliseconds(freeze.ms)
        let step = lastStep
        let isOpening = freeze.since < Freeze.opening
        var measured = attributes
        measured["screen"] = .name(freeze.screen)
        measured["ms"] = .double(freeze.ms)
        measured["slow"] = true
        measured["opening"] = .bool(isOpening)
        if let worked = freeze.worked { measured["worked_ms"] = .double(worked) }
        measured["since_shown_ms"] = .double(freeze.since)
        // The last thing the app did, by the fixed phrase of its note, and how long ago.
        if let step {
            measured["last_step"] = .name(step.message)
            measured["last_step_ms"] = .double(Stopwatch.milliseconds(ContinuousClock.now - step.at))
        }
        note("screen froze", area: "navigation", measured)
        // Cut short, it still raises: a freeze told twice beats one never told.
        try? await Task.sleep(for: settle)
        guard !wasSlow(since: began) else { return }
        raise(
            Issue(area: freeze.screen, kind: "Slow: screen froze", code: nil, isWarning: true),
            detail: isOpening ? "opening" : step?.message ?? "in use", ms: freeze.ms,
            during: began...ended)
    }
}
