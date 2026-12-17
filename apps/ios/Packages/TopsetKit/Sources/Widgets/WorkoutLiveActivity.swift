import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

/// The running workout on the Lock Screen and in the Dynamic Island. While
/// a rest runs, the rest is the biggest thing on it, drawn the way the Clock
/// app draws a timer, with the next set and a round ✓ under it. At zero the
/// ring fills, the time counts up in grey and the next set turns blue; when
/// Topset is running then, this activity alerts with one chime instead of a
/// notification. With no rest, the next set takes the top row. The expanded
/// island is the same layout, so the ✓ sits in the same place. Always dark,
/// like the workout screen.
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
                ExpandedLeading(state: state, phase: phase)
            }
            DynamicIslandExpandedRegion(.trailing) {
                switch phase {
                case .resting: RestTime(phase: phase, font: .expandedTimer)
                case .restOver: RestTime(phase: phase, font: .liveOverrun)
                default: LiveClock(startedAt: startedAt)
                }
            }
            DynamicIslandExpandedRegion(.bottom) {
                switch phase {
                case .resting, .restOver: NextCard(state: state, phase: phase, radius: 22)
                default: LiveBody(state: state, phase: phase)
                }
            }
        } compactLeading: {
            CompactLeading(state: state, phase: phase)
        } compactTrailing: {
            CompactTrailing(state: state, phase: phase)
        } minimal: {
            switch phase {
            case .resting:
                // The time itself, as the Clock app's timer shows it.
                RestTime(phase: phase, font: .minimalNumber).frame(maxWidth: 44)
            case .restOver: FullRing(size: 24)
            default: SetsRing(state: state, size: 22)
            }
        }
        .widgetURL(DeepLink.workout.url)
        .keylineTint(Palette.accentText)
    }
}

/// The left of the expanded island: the ring and "Rest" while resting,
/// otherwise the workout's name, since the set below carries the drawing.
struct ExpandedLeading: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        switch phase {
        case .resting(let span):
            HStack(spacing: Space.s2) {
                RestRing(span: span, size: 36, symbol: true)
                Text("Rest").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
            }
        case .restOver:
            HStack(spacing: Space.s2) {
                FullRing(size: 36)
                Text("Rest over").font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.accentText)
            }
        default:
            Text(verbatim: state.name).font(.topsetFootnote.weight(.semibold)).foregroundStyle(Palette.ink2)
        }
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

/// What the Lock Screen and the expanded island share: the top row, then
/// the next set under a running rest, the target and last time under a
/// ready set, or the button that opens the app.
struct LiveBody: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            LiveFigure(state: state, phase: phase)
            switch phase {
            case .resting, .restOver: NextCard(state: state, phase: phase)
            case .ready:
                if let line = state.next?.readyLine {
                    Text(verbatim: line).font(.topsetFootnote).foregroundStyle(Palette.ink2).lineLimit(1)
                }
            case .allLogged, .empty: LiveButtons(phase: phase)
            }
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
            .foregroundStyle(Palette.ink2)
            .multilineTextAlignment(.trailing)
            .frame(maxWidth: 64, alignment: .trailing)
    }
}

extension Font {
    /// The rest counting down on the Lock Screen: the one big number while you rest.
    static let liveTimer = Font.system(size: 56, weight: .heavy, design: .rounded).monospacedDigit()
    /// The rest in the expanded island, beside the camera.
    static let expandedTimer = Font.system(size: 44, weight: .heavy, design: .rounded).monospacedDigit()
    /// How long the rest has run over, smaller and grey.
    static let liveOverrun = Font.system(size: 34, weight: .bold, design: .rounded).monospacedDigit()
    /// The set when no rest runs.
    static let liveNumber = Font.system(size: 36, weight: .heavy, design: .rounded).monospacedDigit()
    /// The set under a running rest.
    static let liveFigure = Font.system(size: 24, weight: .bold, design: .rounded).monospacedDigit()
    /// The rest in the minimal island.
    static let minimalNumber = Font.system(size: 13, weight: .bold, design: .rounded).monospacedDigit()
    /// The compact island's right side.
    static let compactNumber = Font.system(size: 15, weight: .bold, design: .rounded).monospacedDigit()
}

#Preview("Live Activity", as: .content, using: LiveActivitySamples.attributes) {
    WorkoutLiveActivity()
} contentStates: {
    LiveActivitySamples.resting
    LiveActivitySamples.restOver
    LiveActivitySamples.ready
    LiveActivitySamples.allLogged
}
