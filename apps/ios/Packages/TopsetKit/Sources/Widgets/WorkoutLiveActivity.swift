import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

/// The running workout on the Lock Screen and in the Dynamic Island. It
/// answers one question, what do I do next: the next set in big type, the
/// rest beside it in blue over a draining bar, and one Log button that works
/// without unlocking. At zero the rest stays up as "Rest over", counting up.
/// The expanded island is the same layout, so the button sits in the same
/// place. Always dark, like the workout screen.
public struct WorkoutLiveActivity: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            WorkoutLockScreenView(state: context.state, startedAt: context.attributes.startedAt)
                .activityBackgroundTint(Palette.bg)
                .activitySystemActionForegroundColor(Palette.ink)
                .environment(\.colorScheme, .dark)
                .widgetURL(DeepLink.workout.url)
        } dynamicIsland: { context in
            island(context.state, startedAt: context.attributes.startedAt)
        }
    }

    private func island(_ state: WorkoutActivityAttributes.ContentState, startedAt: Date) -> DynamicIsland {
        let phase = state.phase(at: .now)
        return DynamicIsland {
            DynamicIslandExpandedRegion(.leading) {
                LiveIcon(exerciseID: state.next?.exerciseID, size: 36)
            }
            DynamicIslandExpandedRegion(.trailing) {
                LiveClock(startedAt: startedAt)
            }
            DynamicIslandExpandedRegion(.bottom) {
                LiveBody(state: state, phase: phase)
            }
        } compactLeading: {
            LiveIcon(exerciseID: state.next?.exerciseID, size: 24)
        } compactTrailing: {
            CompactTrailing(state: state, phase: phase)
        } minimal: {
            if case .resting(let span) = phase {
                RestRing(span: span, size: 24)
            } else {
                SetsRing(state: state, size: 22)
            }
        }
        .widgetURL(DeepLink.workout.url)
        .keylineTint(Palette.accentText)
    }
}

/// The Lock Screen banner: the set, the rest and the button, with the
/// standard 14 pt margins. Its height follows what it shows, at most 160 pt.
struct WorkoutLockScreenView: View {
    let state: WorkoutActivityAttributes.ContentState
    let startedAt: Date

    var body: some View {
        LiveBody(state: state, phase: state.phase(at: .now)).padding(14)
    }
}

/// What the Lock Screen and the expanded island share.
struct LiveBody: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            LiveFigure(state: state, phase: phase)
            switch phase {
            case .resting(let span): RestBar(span: span)
            case .restOver: Capsule().fill(Palette.accent).frame(height: 4)
            default: EmptyView()
            }
            LiveButtons(state: state, phase: phase)
        }
    }
}

/// How long the workout has run, small and grey.
struct LiveClock: View {
    let startedAt: Date

    var body: some View {
        Text(startedAt, style: .timer)
            .font(.topsetFootnote.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(Palette.ink3)
            .multilineTextAlignment(.trailing)
            .frame(maxWidth: 64, alignment: .trailing)
    }
}

extension Font {
    /// The set or the rest in the middle of the Lock Screen and expanded island.
    static let liveNumber = Font.system(size: 36, weight: .heavy, design: .rounded).monospacedDigit()
    /// The compact island's right side.
    static let compactNumber = Font.system(size: 15, weight: .bold, design: .rounded).monospacedDigit()
}

#Preview("Live Activity", as: .content, using: LiveActivitySamples.attributes) {
    WorkoutLiveActivity()
} contentStates: {
    LiveActivitySamples.resting
    LiveActivitySamples.ready
    LiveActivitySamples.allLogged
}
