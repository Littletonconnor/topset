import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

/// The run or walk being tracked, on the Lock Screen and in the Dynamic
/// Island. The live screen's order, read in a glance mid-stride: time largest,
/// then distance, mile time and heart rate, with one round Pause or Resume.
/// End stays in the app. Always dark, like the workout's.
public struct RunLiveActivity: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: RunActivityAttributes.self) { context in
            RunLockScreenView(run: context.attributes, state: context.state, stale: context.isStale)
                .activityBackgroundTint(Palette.bg)
                .activitySystemActionForegroundColor(Palette.ink)
                .environment(\.colorScheme, .dark)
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
                Image(systemName: run.symbol).font(.topsetTitle3).foregroundStyle(Palette.accentText)
                    .padding(.leading, Space.s1)
                    .accessibilityLabel(Text(verbatim: run.title))
            }
            DynamicIslandExpandedRegion(.trailing) {
                RunStatus(run: run, state: state, stale: stale).padding(.trailing, Space.s1)
            }
            DynamicIslandExpandedRegion(.bottom) {
                RunLiveBody(state: state, stale: stale, clock: .expandedTimer)
            }
        } compactLeading: {
            Image(systemName: state.isPaused ? "pause.fill" : run.symbol)
                .foregroundStyle(state.isPaused ? Palette.paused : Palette.accentText)
                .accessibilityLabel(state.isPaused ? Text("Paused") : Text(verbatim: run.title))
        } compactTrailing: {
            RunClock(state: state, font: .compactNumber, alignment: .trailing).frame(maxWidth: 56)
        } minimal: {
            Image(systemName: state.isPaused ? "pause.fill" : run.symbol)
                .foregroundStyle(state.isPaused ? Palette.paused : Palette.accentText)
                .accessibilityLabel(state.isPaused ? Text("Paused") : Text(verbatim: run.title))
        }
        .widgetURL(DeepLink.run.url)
        .keylineTint(Palette.accentText)
    }
}

/// The Lock Screen banner: what it is, then the figures.
struct RunLockScreenView: View {
    let run: RunActivityAttributes
    let state: RunActivityAttributes.ContentState
    let stale: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            HStack(spacing: Space.s1) {
                Image(systemName: run.symbol).foregroundStyle(Palette.accentText).accessibilityHidden(true)
                RunStatus(run: run, state: state, stale: stale)
            }
            .font(.topsetFootnote.weight(.semibold))
            RunLiveBody(state: state, stale: stale, clock: .liveTimer)
        }
        .padding(14)
        .background { LiveLand() }
    }
}

/// "Outdoor run", "Paused", or what to do when its figures have stopped moving.
struct RunStatus: View {
    let run: RunActivityAttributes
    let state: RunActivityAttributes.ContentState
    let stale: Bool

    var body: some View {
        Group {
            if state.isPaused {
                Text("Paused").foregroundStyle(Palette.paused)
            } else if stale {
                Text("Open Topset to catch up").foregroundStyle(Palette.attention)
            } else {
                Text(verbatim: run.title).foregroundStyle(Palette.ink2)
            }
        }
        .font(.topsetFootnote.weight(.semibold))
        .lineLimit(1)
    }
}

/// The time beside its button, and the other figures under it.
struct RunLiveBody: View {
    let state: RunActivityAttributes.ContentState
    let stale: Bool
    let clock: Font

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            HStack(spacing: Space.s3) {
                RunClock(state: state, font: clock, alignment: .leading)
                PauseCircle(paused: state.isPaused)
            }
            HStack(alignment: .top, spacing: Space.s5) {
                figure(state.distance, label: Text(verbatim: state.unit), spoken: Text("Distance"))
                figure(state.pace ?? "–:––", label: Text(verbatim: state.paceLabel))
                if let bpm = state.bpm {
                    figure("\(bpm)", label: Text(verbatim: "bpm"), spoken: Text("Heart rate"), color: Palette.dataHRV)
                }
                Spacer(minLength: 0)
            }
            .opacity(stale && !state.isPaused ? 0.5 : 1)
        }
    }

    private func figure(_ value: String, label: Text, spoken: Text? = nil, color: Color = Palette.ink) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: value).font(.liveFigure).foregroundStyle(color)
            label.font(.topsetFootnote).foregroundStyle(Palette.ink2)
        }
        .lineLimit(1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken ?? label)
        .accessibilityValue(spoken == nil ? Text(verbatim: value) : Text("\(value) \(label)"))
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
                Text(verbatim: pausedAt).foregroundStyle(Palette.ink2)
            } else {
                Text(timerInterval: state.clock, countsDown: false).foregroundStyle(Palette.ink)
            }
        }
        .font(font)
        .multilineTextAlignment(alignment)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
    }
}

/// Pause in the system yellow, Resume in blue, coloured as in the app.
struct PauseCircle: View {
    let paused: Bool

    var body: some View {
        if paused { button(ResumeRunIntent()) } else { button(PauseRunIntent()) }
    }

    private func button(_ intent: some AppIntent) -> some View {
        Button(intent: intent) {
            Image(systemName: paused ? "play.fill" : "pause.fill")
                .font(.system(size: 20, weight: .bold))
                .frame(width: 50, height: 50)
        }
        .buttonStyle(.plain)
        .foregroundStyle(paused ? Palette.onAccent : Palette.paused)
        .background(paused ? Palette.accent : Palette.paused.opacity(0.2), in: .circle)
        .accessibilityLabel(paused ? Text("Resume") : Text("Pause"))
    }
}

#Preview("Run", as: .content, using: RunActivitySamples.run) {
    RunLiveActivity()
} contentStates: {
    RunActivitySamples.running
    RunActivitySamples.paused
}
