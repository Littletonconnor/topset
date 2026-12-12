import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

/// The running workout on the Lock Screen and in the Dynamic Island. It reads
/// like the workout page: the set you're on in big type with its target and
/// last time, and one blue Log button that works without unlocking. Between
/// sets the rest takes over as a draining blue bar, the same bar as the
/// workout screen's rest timer, and stays up as "Rest over" when it reaches
/// zero. Always dark, like the workout screen.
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
                LiveIcon(exerciseID: state.next?.exerciseID, size: 44)
            }
            DynamicIslandExpandedRegion(.trailing) {
                LiveCorner(phase: phase, startedAt: startedAt)
            }
            DynamicIslandExpandedRegion(.center) {
                LiveHeadline(state: state, phase: phase)
            }
            DynamicIslandExpandedRegion(.bottom) {
                VStack(spacing: Space.s3) {
                    LiveFigure(state: state, phase: phase)
                    LiveButtons(state: state, phase: phase)
                }
            }
        } compactLeading: {
            SetsRing(state: state, size: 22)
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

/// The Lock Screen banner: headline, the set or the rest, and the buttons.
struct WorkoutLockScreenView: View {
    let state: WorkoutActivityAttributes.ContentState
    let startedAt: Date

    var body: some View {
        let phase = state.phase(at: .now)
        // The Lock Screen gives an activity at most 160 pt and clips the top of
        // anything taller, so the spacing stays tight and the buttons use
        // Apple's minimum height rather than the gym one.
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: Space.s3) {
                LiveIcon(exerciseID: state.next?.exerciseID, size: 36)
                LiveHeadline(state: state, phase: phase)
                LiveCorner(phase: phase, startedAt: startedAt)
            }
            LiveFigure(state: state, phase: phase)
            LiveButtons(state: state, phase: phase)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, 10)
    }
}

/// "DEADLIFT · 4 OF 13 SETS" over "Deadlift · set 2 of 3".
struct LiveHeadline: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetLabel(text: eyebrow)
            Text(verbatim: title)
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var eyebrow: String {
        switch phase {
        case .empty, .allLogged: state.name
        default: state.eyebrow
        }
    }

    private var title: String {
        switch phase {
        case .empty: String(localized: "No exercises yet")
        case .allLogged: String(localized: "Every set logged")
        case .resting: state.next.map { String(localized: "Rest, then \($0.place)") } ?? ""
        case .ready, .restOver: state.next?.title ?? ""
        }
    }
}

/// The top right: how long the workout has run, or "Rest over" in blue.
struct LiveCorner: View {
    let phase: WorkoutActivityAttributes.Phase
    let startedAt: Date

    var body: some View {
        switch phase {
        case .restOver:
            Text("Rest over")
                .font(.topsetMicro)
                .textCase(.uppercase)
                .tracking(0.8)
                .foregroundStyle(Palette.accentText)
                .fixedSize()
        case .resting(let span):
            RestRing(span: span, size: 30)
        default:
            Text(startedAt, style: .timer)
                .font(.topsetFootnote.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Palette.ink3)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 64, alignment: .trailing)
        }
    }
}

extension Font {
    /// The set or the rest in the middle of the Lock Screen and expanded island.
    static let liveNumber = Font.system(size: 32, weight: .heavy, design: .rounded).monospacedDigit()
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
