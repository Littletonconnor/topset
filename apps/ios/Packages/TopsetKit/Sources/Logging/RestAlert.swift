import Activities
import DesignSystem
import Foundation
import Store
import UIKit

/// "Rest over" without a notification: when a rest ends while the lifter is
/// out of the app, the Live Activity itself alerts. The screen wakes on its
/// Rest over state, the island opens with the set that's up, and the chime
/// plays once. Nothing lands in Notification Center, as Apple advises for a
/// Live Activity. It needs Topset running at that moment, which the Health
/// workout session gives it; when iOS has suspended Topset anyway, the
/// activity still turns to Rest over on its own at its stale date, silently.
/// It follows the workout's rest timer: one at a time, moved when the rest is
/// lengthened or shortened, taken back when it ends.
enum RestAlert {
    private static var pending: Task<Void, Never>?

    /// Matches the alert to the rest timer: waits for its end, or cancels when
    /// there is no rest left or the lifter turned Sound when rest ends off.
    static func follow(_ workout: Workout, athlete: Athlete?, now: Date = .now) {
        cancel()
        guard wanted(by: athlete), let seconds = interval(until: workout.restEndsAt, now: now) else { return }
        let sound = athlete?.preferences?.sounds ?? true
        pending = Task {
            // Cancelled when the rest moves or ends; that is normal, so no error.
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, workout.status == .inProgress else { return }
            // In the app, the dock and its chime already say it.
            guard UIApplication.shared.applicationState != .active else { return }
            WorkoutActivity.alertRestOver(workout, sound: sound)
        }
    }

    /// Whether the lifter wants the end of a rest to sound: Sound when rest
    /// ends and Live Activities both on.
    static func wanted(by athlete: Athlete?) -> Bool {
        let preferences = athlete?.preferences
        return (preferences?.notifyRestDone ?? true) && (preferences?.liveActivity ?? true)
    }

    /// Seconds until the rest ends, or nil when it already has (or there is none).
    static func interval(until restEndsAt: Date?, now: Date) -> TimeInterval? {
        guard let restEndsAt else { return nil }
        let seconds = restEndsAt.timeIntervalSince(now)
        return seconds >= 1 ? seconds : nil
    }

    /// Takes back an alert that has not sounded yet.
    static func cancel() {
        pending?.cancel()
        pending = nil
    }
}
