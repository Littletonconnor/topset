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
        /// True when the SDK already reports this one, with the code that was running.
        let hasOwnReport: Bool

        public init(on screen: String, ms: Double, hasOwnReport: Bool = false) {
            self.screen = screen
            self.ms = ms
            self.hasOwnReport = hasOwnReport
        }
    }

    /// Notes something the lifter waited for and how long it took, and raises
    /// it once per launch when it ran past its budget, so a slow
    /// phone shows up without anyone saying so. A wait timed in steps says which took longest.
    public static func timing(
        _ message: StaticString, area: StaticString, _ wait: Wait, _ attributes: [String: Value] = [:]
    ) {
        let isSlow = wait.ms > wait.budget
        var measured = attributes
        measured["ms"] = .double(wait.ms)
        measured["slow"] = .bool(isSlow)
        for (name, ms) in wait.steps { measured["\(name)_ms"] = .double(ms) }
        note(message, area: area, measured)
        guard isSlow else { return }
        markSlow()
        let slow = Issue(area: "\(area)", kind: "Slow: \(message)", code: nil, isWarning: true)
        let longest = wait.steps.max { $0.value < $1.value }.map { "\($0.key)" }
        raise(slow, detail: longest, ms: wait.ms)
    }

    /// Notes that `screen` stood still, and raises it once per launch for each
    /// screen unless something else already reported the same moment: the SDK,
    /// or a timed wait that was being drawn.
    /// - Parameter settle: how long a timed wait has to say it was the cause.
    public static func froze(
        _ freeze: Freeze, settle: Duration = .seconds(1), _ attributes: [String: Value] = [:]
    ) async {
        let began = ContinuousClock.now - .milliseconds(freeze.ms)
        var measured = attributes
        measured["screen"] = .name(freeze.screen)
        measured["ms"] = .double(freeze.ms)
        measured["slow"] = true
        note("screen froze", area: "navigation", measured)
        guard !freeze.hasOwnReport else { return }
        // Cut short, it still raises: a freeze told twice beats one never told.
        try? await Task.sleep(for: settle)
        guard !wasSlow(since: began) else { return }
        raise(Issue(area: freeze.screen, kind: "Slow: screen froze", code: nil, isWarning: true), ms: freeze.ms)
    }
}
