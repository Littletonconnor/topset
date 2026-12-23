import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

/// The running workout on the Lock Screen and in the Dynamic Island: the
/// lifter on the land doing the next lift, in the light of the hour, with
/// three lines and a round ✓. While a rest runs, the time left is the biggest
/// thing on it, and the rest drains round the ✓. At zero the ring fills and
/// the set takes the time's place, as a Time Sensitive notification chimes.
/// The island is always night.
public struct WorkoutLiveActivity: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            WorkoutLockScreenView(state: context.state, startedAt: context.attributes.startedAt)
                .activityBackgroundTint(Palette.bg)
                .activitySystemActionForegroundColor(Palette.ink)
                .widgetURL(DeepLink.workout.url)
        } dynamicIsland: { context in
            island(context.state, startedAt: context.attributes.startedAt)
        }
    }

    private func island(_ state: WorkoutActivityAttributes.ContentState, startedAt: Date) -> DynamicIsland {
        let phase = state.phase(at: .now)
        return DynamicIsland {
            DynamicIslandExpandedRegion(.leading) {
                Text(verbatim: state.next?.exercise ?? state.name)
                    .font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink).lineLimit(2)
                    .minimumScaleFactor(0.8).padding(.leading, Space.s1)
            }
            DynamicIslandExpandedRegion(.trailing) {
                switch phase {
                case .resting: RestTime(phase: phase, font: .expandedTimer).foregroundStyle(Palette.ink)
                case .restOver: EmptyView()
                default: LiveClock(startedAt: startedAt)
                }
            }
            DynamicIslandExpandedRegion(.bottom) {
                IslandBody(state: state, phase: phase)
            }
        } compactLeading: {
            CompactLeading(state: state, phase: phase)
        } compactTrailing: {
            CompactTrailing(state: state, phase: phase)
        } minimal: {
            switch phase {
            case .resting:
                // The time itself, as the Clock app's timer shows it.
                RestTime(phase: phase, font: .minimalNumber).foregroundStyle(Palette.accentText).frame(maxWidth: 44)
            case .restOver: FullRing(size: 24)
            default: SetsRing(state: state, size: 22)
            }
        }
        .widgetURL(DeepLink.workout.url)
        .keylineTint(Palette.accentText)
    }
}

/// The Lock Screen banner: three lines, the lifter and the button.
struct WorkoutLockScreenView: View {
    let state: WorkoutActivityAttributes.ContentState
    let startedAt: Date

    var body: some View {
        let phase = state.phase(at: .now)
        LiveScene(exerciseID: state.sceneID) {
            LiveFigure(state: state, phase: phase, startedAt: startedAt)
        } action: {
            LiveAction(state: state, phase: phase)
        }
    }
}

/// The foot of the expanded island: the lifter beside the next set and its button.
struct IslandBody: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        IslandScene(exerciseID: state.sceneID) {
            figure.font(.liveFigure).lineLimit(1).minimumScaleFactor(0.7)
            if state.next != nil {
                Text(verbatim: line).font(.topsetCallout.weight(.semibold)).lineLimit(1)
            }
        } action: {
            LiveAction(state: state, phase: phase)
        }
    }

    private var figure: Text {
        if let next = state.next { return Text(verbatim: next.figure) }
        return state.isEmpty ? Text("Pick your first lift") : Text("^[\(state.setsDone) set](inflect: true)")
    }

    /// "Set 3", or "Set 3 is up" once the rest is over.
    private var line: String {
        if case .restOver = phase { return state.upNowLine }
        return state.upNow
    }
}

nonisolated extension WorkoutActivityAttributes.ContentState {
    /// The lift in the picture: the next one, a lifter carrying the weights
    /// back once every set is logged, or a squat before there is anything.
    var sceneID: String {
        if let id = next?.exerciseID, !id.isEmpty { return id }
        return isEmpty ? "back-squat" : "front-rack-carry"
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
    static let liveTimer = Font.system(size: 52, weight: .heavy, design: .rounded).monospacedDigit()
    /// The rest in the expanded island, beside the camera.
    static let expandedTimer = Font.system(size: 44, weight: .heavy, design: .rounded).monospacedDigit()
    /// The set when no rest runs.
    static let liveNumber = Font.system(size: 40, weight: .heavy, design: .rounded).monospacedDigit()
    /// The set, or a run's distance, in the expanded island.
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
