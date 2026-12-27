import DesignSystem
import Health
import Logging
import Store
import SwiftUI
import Training

/// Puts the closed workout, or the cardio put away, above the tab bar on
/// every tab; with both under way, one bar shows both and opens into a bubble
/// to go to either. Only iOS versions with `tabViewBottomAccessory(isEnabled:)` can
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

    /// Where the bar was when it was tapped, while the bubble is open.
    @State private var bubble: CGRect?
    /// The app's own light or dark. Inside the bar, iOS flips it with whatever scrolls behind the glass.
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        if #available(iOS 26.1, *) {
            content.environment(\.liveBarShown, isShown)
                .tabViewBottomAccessory(isEnabled: isShown) {
                    // Solid, so the clock reads over any picture.
                    bar.frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Palette.surface2, in: .capsule)
                        .environment(\.colorScheme, scheme)
                }
                .overlay {
                    if let bubble, let workout, let run = awayRun {
                        LiveBubble(
                            workout: workout, athlete: athlete, run: run, bar: bubble,
                            onOpen: { leave(for: onOpen) }, onOpenRun: { leave(for: onOpenRun) },
                            onClose: { Motion.animate(.exit) { self.bubble = nil } })
                    }
                }
                .cue(.lightTap, trigger: bubble != nil)
                // One of them ended: the next pair starts as a bar.
                .onChange(of: isBoth) { bubble = nil }
        } else {
            content
        }
    }

    @ViewBuilder private var bar: some View {
        if let run = awayRun, let tracker = run.tracker {
            if let workout {
                BothAccessory(workout: workout, track: tracker.track, activity: run.activity) { frame in
                    Motion.animate(.enter) { bubble = frame }
                }
            } else {
                RunAccessory(
                    track: tracker.track, activity: run.activity, onOpen: onOpenRun,
                    onPause: { tracker.pause() }, onResume: { tracker.resume() })
            }
        } else if let workout {
            WorkoutAccessory(workout: workout, athlete: athlete, onOpen: onOpen)
        }
    }

    private func leave(for open: () -> Void) {
        bubble = nil
        open()
    }

    private var isBoth: Bool { awayRun != nil && workout != nil }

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
