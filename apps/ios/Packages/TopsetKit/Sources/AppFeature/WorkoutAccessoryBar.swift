import DesignSystem
import Health
import Logging
import Store
import SwiftUI
import Training

/// Puts the closed workout, or the cardio put away, above the tab bar on
/// every tab. Only iOS versions with `tabViewBottomAccessory(isEnabled:)` can
/// hide it again in place; on older ones it stays off, Home's "Workout still
/// open" card is the way back to a workout, and a run can't be put away.
struct WorkoutAccessoryBar: ViewModifier {
    let workout: Workout?
    let athlete: Athlete?
    let run: LiveRun?
    /// The run is on screen, not in the bar.
    let runShown: Bool
    let onOpen: () -> Void
    let onOpenRun: () -> Void

    func body(content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content.environment(\.liveBarShown, isShown).tabViewBottomAccessory(isEnabled: isShown) {
                if let run = awayRun, let tracker = run.tracker {
                    RunAccessory(
                        track: tracker.track, activity: run.activity, onOpen: onOpenRun,
                        onPause: { tracker.pause() }, onResume: { tracker.resume() })
                } else if let workout {
                    WorkoutAccessory(workout: workout, athlete: athlete, onOpen: onOpen)
                }
            }
        } else {
            content
        }
    }

    /// Whether a workout or run rides in the bar now.
    var isShown: Bool { RunAccessoryBar.available && (awayRun != nil || workout != nil) }

    /// A run that is tracking off screen.
    private var awayRun: LiveRun? {
        guard let run, !runShown, run.tracker != nil, run.saved == nil else { return nil }
        return run
    }
}

/// Whether a run can be put away to the bar above the tab bar.
enum RunAccessoryBar {
    static var available: Bool {
        if #available(iOS 26.1, *) { return true }
        return false
    }
}
