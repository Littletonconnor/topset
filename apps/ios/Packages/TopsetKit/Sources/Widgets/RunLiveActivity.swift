import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

/// The run, class or other cardio being tracked, on the Lock Screen and in the Dynamic
/// Island: a runner on the same land as the trail, in the light of the hour.
/// Three lines, read in a glance mid-stride: the distance (or a class's name), the time largest,
/// then the mile time and heart rate, with one round Pause or Resume. End
/// stays in the app.
public struct RunLiveActivity: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: RunActivityAttributes.self) { context in
            RunLockScreenView(run: context.attributes, state: context.state, stale: context.isStale)
                .activityBackgroundTint(Palette.bg)
                .activitySystemActionForegroundColor(Palette.ink)
                .widgetURL(DeepLink.run.url)
        } dynamicIsland: { context in
            island(context.attributes, context.state, stale: context.isStale)
        }
    }

    private func island(
        _ run: RunActivityAttributes, _ state: RunActivityAttributes.ContentState, stale: Bool
    ) -> DynamicIsland {
        DynamicIsland {
            DynamicIslandExpandedRegion(.leading) {
                RunStatus(run: run, state: state, stale: stale).padding(.leading, Space.s1)
            }
            DynamicIslandExpandedRegion(.trailing) {
                RunClock(state: state, font: .expandedTimer, alignment: .trailing)
            }
            DynamicIslandExpandedRegion(.bottom) {
                IslandScene(exerciseID: run.sceneID) {
                    if let distance = state.distanceText {
                        Text(verbatim: distance).font(.liveFigure).lineLimit(1)
                    }
                    RunPace(state: state, stale: stale)
                } action: {
                    PauseCircle(paused: state.isPaused)
                }
            }
        } compactLeading: {
            RunMark(run: run, isPaused: state.isPaused)
        } compactTrailing: {
            RunClock(state: state, font: .compactNumber, alignment: .trailing).frame(maxWidth: 56)
        } minimal: {
            RunMark(run: run, isPaused: state.isPaused)
        }
        .widgetURL(DeepLink.run.url)
        .keylineTint(Palette.accentText)
    }
}

/// The runner, or a yellow pause sign once paused.
struct RunMark: View {
    let run: RunActivityAttributes
    let isPaused: Bool

    var body: some View {
        if isPaused {
            Image(systemName: "pause.fill").foregroundStyle(Palette.paused).accessibilityLabel(Text("Paused"))
        } else {
            ExerciseIcon(run.sceneID, size: 24)
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: run.title))
        }
    }
}

/// The Lock Screen banner: three lines, the runner and the button.
struct RunLockScreenView: View {
    let run: RunActivityAttributes
    let state: RunActivityAttributes.ContentState
    let stale: Bool

    var body: some View {
        LiveScene(exerciseID: run.sceneID) {
            VStack(alignment: .leading, spacing: 0) {
                if let distance = state.distanceText, !state.isPaused, !stale {
                    Text(verbatim: distance).font(.topsetCallout.weight(.semibold))
                        .accessibilityLabel(Text("Distance"))
                        .accessibilityValue(Text(verbatim: distance))
                } else {
                    RunStatus(run: run, state: state, stale: stale, isOverSky: true)
                }
                RunClock(state: state, font: .liveTimer, alignment: .leading)
                RunPace(state: state, stale: stale, leadsWithDistance: state.isPaused || stale)
            }
        } action: {
            PauseCircle(paused: state.isPaused)
        }
    }
}

/// "8:31 a mile · 148 bpm", with the distance first where it has no line of its own.
struct RunPace: View {
    let state: RunActivityAttributes.ContentState
    let stale: Bool
    var leadsWithDistance = false

    var body: some View {
        Text(verbatim: state.paceLine(leadsWithDistance: leadsWithDistance))
            .font(.topsetCallout.weight(.semibold)).monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .opacity(stale && !state.isPaused ? 0.75 : 1)
    }
}

nonisolated extension RunActivityAttributes.ContentState {
    /// "2.71 mi"; nil for a class or a machine.
    var distanceText: String? { distance.map { "\($0) \(unit)" } }

    /// The figures that are known, in one line.
    func paceLine(leadsWithDistance: Bool) -> String {
        let pace = self.pace.map { unit == "mi" ? String(localized: "\($0) a mile") : String(localized: "\($0) a km") }
        return [leadsWithDistance ? distanceText : nil, pace, bpm.map { "\($0) bpm" }]
            .compactMap(\.self).joined(separator: " · ")
    }
}

nonisolated extension RunActivityAttributes {
    /// The drawing of who is out there.
    var sceneID: String { exerciseID ?? (treadmill ? "treadmill-" : "") + (walking ? "walk" : "run") }
}

/// "Outdoor run", "Paused", or what to do when its figures have stopped moving.
struct RunStatus: View {
    let run: RunActivityAttributes
    let state: RunActivityAttributes.ContentState
    let stale: Bool
    /// Over the sky it keeps the scene's ink: yellow and orange fade into a bright one.
    var isOverSky = false

    var body: some View {
        Group {
            if state.isPaused {
                Text("Paused").foregroundStyle(isOverSky ? AnyShapeStyle(.foreground) : AnyShapeStyle(Palette.paused))
            } else if stale {
                Text("Open Topset to catch up")
                    .foregroundStyle(isOverSky ? AnyShapeStyle(.foreground) : AnyShapeStyle(Palette.attention))
            } else {
                Text(verbatim: run.title)
            }
        }
        .font(.topsetCallout.weight(.semibold))
        .lineLimit(1)
        .minimumScaleFactor(0.75)
    }
}

/// Moving time: a system timer, so it ticks with the app asleep, and still once paused.
struct RunClock: View {
    let state: RunActivityAttributes.ContentState
    let font: Font
    let alignment: TextAlignment

    var body: some View {
        Group {
            if let pausedAt = state.pausedAt {
                Text(verbatim: pausedAt).opacity(0.7)
            } else {
                Text(timerInterval: state.clock, countsDown: false)
            }
        }
        .font(font)
        .multilineTextAlignment(alignment)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
    }
}

/// Pause on the system yellow, Resume in blue: solid, because the land is behind them.
struct PauseCircle: View {
    let paused: Bool

    var body: some View {
        if paused { button(ResumeRunIntent()) } else { button(PauseRunIntent()) }
    }

    private func button(_ intent: some AppIntent) -> some View {
        Button(intent: intent) {
            Image(systemName: paused ? "play.fill" : "pause.fill")
                .font(.system(size: 18, weight: .bold))
                .frame(width: HitTarget.min, height: HitTarget.min)
        }
        .buttonStyle(.plain)
        .foregroundStyle(paused ? Palette.onAccent : .black)
        .background(paused ? Palette.accent : Color.yellow, in: .circle)
        .accessibilityLabel(paused ? Text("Resume") : Text("Pause"))
    }
}

#Preview("Run", as: .content, using: RunActivitySamples.run) {
    RunLiveActivity()
} contentStates: {
    RunActivitySamples.running
    RunActivitySamples.paused
}
