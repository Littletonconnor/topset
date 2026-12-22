import Activities
import Foundation

/// Which readings reach the Lock Screen. GPS and steps arrive every second,
/// more often than a glance needs or iOS likes, so figures move on every five;
/// a pause or resume shows at once. Unchanged figures are sent again each
/// minute, so standing at a crossing never reads as out of date.
struct RunActivityGate {
    static let every: TimeInterval = 5
    static let refresh: TimeInterval = 60

    private var last: (state: RunActivityAttributes.ContentState, at: Date)?

    /// Whether to send `state` now; remembers it when so.
    mutating func lets(_ state: RunActivityAttributes.ContentState, at now: Date) -> Bool {
        if let last, last.state.isPaused == state.isPaused {
            let since = now.timeIntervalSince(last.at)
            guard since >= (last.state == state ? Self.refresh : Self.every) else { return false }
        }
        last = (state, now)
        return true
    }
}
