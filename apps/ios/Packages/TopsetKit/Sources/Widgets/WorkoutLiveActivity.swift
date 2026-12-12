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

/// The middle row: the set in big type with its target and last time, or
/// the rest counting down over its draining bar.
struct LiveFigure: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        switch phase {
        case .resting(let span):
            VStack(spacing: Space.s1) {
                HStack(alignment: .lastTextBaseline) {
                    Text(timerInterval: span, countsDown: true)
                        .font(.liveNumber)
                        .foregroundStyle(Palette.accentText)
                    Spacer(minLength: Space.s2)
                    detail(top: String(localized: "Next"), bottom: state.next?.figure, emphasised: true)
                }
                RestBar(span: span)
            }
        case .restOver(let since):
            HStack(alignment: .lastTextBaseline) {
                Text(verbatim: state.next?.figure ?? "").font(.liveNumber).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                // Counts up from the end of the rest: how long you've been over.
                Text("Over \(Text(since, style: .timer))")
                    .font(.topsetFootnote.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Palette.accentText)
            }
        case .ready:
            HStack(alignment: .lastTextBaseline) {
                Text(verbatim: state.next?.figure ?? "")
                    .font(.liveNumber)
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: Space.s2)
                detail(
                    top: state.next?.target,
                    bottom: state.next?.lastTime.map { String(localized: "Last time \($0)") }, emphasised: false)
            }
        case .allLogged:
            HStack(alignment: .lastTextBaseline) {
                Text(verbatim: "\(state.setsDone)").font(.liveNumber).foregroundStyle(Palette.ink)
                Text(verbatim: String(localized: "of \(state.setsTotal) sets"))
                    .font(.topsetTitle3)
                    .foregroundStyle(Palette.ink2)
                Spacer(minLength: 0)
            }
        case .empty:
            Text("Add the first exercise in Topset. Its sets will show here.")
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink2)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func detail(top: String?, bottom: String?, emphasised: Bool) -> some View {
        VStack(alignment: .trailing, spacing: 0) {
            if let top {
                Text(verbatim: top).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            if let bottom {
                Text(verbatim: bottom)
                    .font(emphasised ? .topsetTitle3 : .topsetFootnote)
                    .monospacedDigit()
                    .foregroundStyle(emphasised ? Palette.ink : Palette.ink2)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .multilineTextAlignment(.trailing)
    }
}

/// The rest's draining bar: full when the rest starts, empty at zero. The
/// system animates it, so it keeps moving with the app closed.
struct RestBar: View {
    let span: ClosedRange<Date>

    var body: some View {
        ProgressView(timerInterval: span, countsDown: true) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .progressViewStyle(.linear)
        .tint(Palette.accent)
        .labelsHidden()
    }
}

/// The rest as a small draining ring, for the corners and the island.
struct RestRing: View {
    let span: ClosedRange<Date>
    let size: CGFloat

    var body: some View {
        ProgressView(timerInterval: span, countsDown: true) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .progressViewStyle(.circular)
        .tint(Palette.accentText)
        .labelsHidden()
        .frame(width: size, height: size)
    }
}

/// The sets done as a ring, for the Dynamic Island.
struct SetsRing: View {
    let state: WorkoutActivityAttributes.ContentState
    let size: CGFloat

    var body: some View {
        if state.isEmpty {
            StackMark(size: size)
        } else {
            ProgressView(value: Double(min(state.setsDone, state.setsTotal)), total: Double(state.setsTotal))
                .progressViewStyle(.circular)
                .tint(Palette.accentText)
                .labelsHidden()
                .frame(width: size, height: size)
                .accessibilityLabel(Text(verbatim: state.progressText))
        }
    }
}

/// The right of the compact island: the rest left in blue, "Go" once it's
/// over, otherwise the next set.
struct CompactTrailing: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        switch phase {
        case .resting(let span):
            Text(timerInterval: span, countsDown: true)
                .font(.compactNumber)
                .foregroundStyle(Palette.accentText)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 48)
        case .restOver:
            Text("Go").font(.compactNumber).foregroundStyle(Palette.accentText)
        case .ready:
            Text(verbatim: state.next?.figure ?? "")
                .font(.compactNumber)
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: 72)
        case .allLogged:
            Image(systemName: "checkmark").font(.compactNumber).foregroundStyle(Palette.accentText)
        case .empty:
            EmptyView()
        }
    }
}

/// The buttons. Log set runs an intent in the app, which writes the set,
/// starts the rest and updates this activity; +15 s shows only while
/// resting. Finishing and adding an exercise open the app, because both need
/// more than one tap.
struct LiveButtons: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        HStack(spacing: Space.s2) {
            switch phase {
            case .resting:
                Button(intent: AddRestIntent()) {
                    Text(verbatim: "+15 s").frame(maxWidth: .infinity, minHeight: HitTarget.min)
                }
                .tint(Palette.fillControlStrong)
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: 110)
                logButton
            case .ready, .restOver:
                logButton
            case .allLogged:
                link(String(localized: "Finish in Topset"), systemImage: "flag.checkered")
            case .empty:
                link(String(localized: "Add an exercise"), systemImage: "plus")
            }
        }
        .font(.topsetCallout.weight(.semibold))
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
    }

    private var logButton: some View {
        Button(intent: LogNextSetIntent()) {
            Label(state.logTitle, systemImage: "checkmark").frame(maxWidth: .infinity, minHeight: HitTarget.min)
        }
        .tint(Palette.accent)
        .foregroundStyle(Palette.onAccent)
    }

    private func link(_ title: String, systemImage: String) -> some View {
        Link(destination: DeepLink.workout.url ?? URL(filePath: "/")) {
            Label(title, systemImage: systemImage)
                .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                .foregroundStyle(Palette.onAccent)
                .background(Palette.accent, in: .capsule)
        }
    }
}

/// The next exercise's drawing on a blue tile, or the Stack mark.
struct LiveIcon: View {
    let exerciseID: String?
    let size: CGFloat

    var body: some View {
        if let exerciseID, !exerciseID.isEmpty {
            ExerciseIcon(exerciseID, size: size, style: .current)
        } else {
            StackMark(size: size)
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
