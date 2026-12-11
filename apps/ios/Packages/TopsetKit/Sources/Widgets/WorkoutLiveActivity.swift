import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

/// The running workout on the Lock Screen and in the Dynamic Island: the rest
/// countdown, the next set, and Log set and +15 s buttons that work without
/// opening the app. Always dark, like the workout screen.
public struct WorkoutLiveActivity: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            WorkoutLockScreenView(state: context.state)
                .activityBackgroundTint(Palette.bg)
                .activitySystemActionForegroundColor(Palette.ink)
                .environment(\.colorScheme, .dark)
                .widgetURL(DeepLink.workout.url)
        } dynamicIsland: { context in
            island(context.state)
        }
    }

    private func island(_ state: WorkoutActivityAttributes.ContentState) -> DynamicIsland {
        DynamicIsland {
            DynamicIslandExpandedRegion(.leading) {
                LiveIcon(exerciseID: state.nextExerciseID, size: 40)
            }
            DynamicIslandExpandedRegion(.trailing) {
                RestCountdown(state: state, font: .numberSmall).foregroundStyle(Palette.accent)
            }
            DynamicIslandExpandedRegion(.center) {
                LiveHeadline(state: state)
            }
            DynamicIslandExpandedRegion(.bottom) {
                LiveButtons(state: state)
            }
        } compactLeading: {
            LiveIcon(exerciseID: nil, size: 22)
        } compactTrailing: {
            RestCountdown(state: state, font: .caption.weight(.semibold))
                .foregroundStyle(Palette.accent)
                .frame(maxWidth: 44)
        } minimal: {
            if let rest = state.rest(at: .now) {
                ProgressView(timerInterval: rest, countsDown: true) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .progressViewStyle(.circular)
                .tint(Palette.accent)
            } else {
                LiveIcon(exerciseID: nil, size: 22)
            }
        }
        .widgetURL(DeepLink.workout.url)
        .keylineTint(Palette.accent)
    }
}

/// The Lock Screen banner: what is next, the rest left, sets done, and the two buttons.
struct WorkoutLockScreenView: View {
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            HStack(alignment: .center, spacing: Space.s3) {
                LiveIcon(exerciseID: state.nextExerciseID, size: 44)
                LiveHeadline(state: state)
                Spacer(minLength: Space.s2)
                VStack(alignment: .trailing, spacing: 0) {
                    WidgetLabel(text: "Rest")
                    RestCountdown(state: state, font: .numberLarge).foregroundStyle(Palette.accent)
                }
            }
            ProgressView(value: Double(state.setsDone), total: Double(max(state.setsTotal, 1)))
                .tint(Palette.accent)
                .accessibilityLabel(Text(verbatim: state.progressText))
            LiveButtons(state: state)
        }
        .padding(Space.s4)
    }
}

/// "PUSH A · 4 OF 15 SETS" over "Next: Bench Press 185 × 8".
struct LiveHeadline: View {
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            WidgetLabel(text: "\(state.name) · \(state.progressText)")
            Text(verbatim: state.next.map { "Next: \($0)" } ?? "Every set logged")
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The rest timer, counted down by the system; the sets done when none runs.
struct RestCountdown: View {
    let state: WorkoutActivityAttributes.ContentState
    let font: Font

    var body: some View {
        Group {
            if let rest = state.rest(at: .now) {
                Text(timerInterval: rest, countsDown: true)
            } else {
                Text(verbatim: "\(state.setsDone)/\(state.setsTotal)")
            }
        }
        .font(font)
        .monospacedDigit()
        .multilineTextAlignment(.trailing)
    }
}

/// +15 s and Log set. Each runs an intent in the app, which writes the set
/// and updates this activity.
struct LiveButtons: View {
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: Space.s2) {
            Button(intent: AddRestIntent()) {
                Text(verbatim: "+15 s").frame(maxWidth: .infinity, minHeight: HitTarget.min)
            }
            .tint(Palette.fillControlStrong)
            .foregroundStyle(Palette.ink)
            Button(intent: LogNextSetIntent()) {
                Label("Log set", systemImage: "checkmark").frame(maxWidth: .infinity, minHeight: HitTarget.min)
            }
            .tint(Palette.accent)
            .foregroundStyle(Palette.onAccent)
            .disabled(state.next == nil)
        }
        .font(.topsetCallout.weight(.semibold))
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
    }
}

/// The next exercise's drawing on a volt tile, or the Stack mark.
struct LiveIcon: View {
    let exerciseID: String?
    let size: CGFloat

    var body: some View {
        if let exerciseID {
            ExerciseIcon(exerciseID, size: size, style: .current)
        } else {
            StackMark(size: size)
        }
    }
}

extension Font {
    /// The rest countdown on the Lock Screen.
    static let numberLarge = Font.system(size: 28, weight: .heavy).monospacedDigit()
    /// The rest countdown in the expanded Dynamic Island.
    static let numberSmall = Font.system(size: 22, weight: .heavy).monospacedDigit()
}

#Preview("Lock Screen", as: .content, using: WorkoutActivityAttributes(workoutID: "ses_preview", startedAt: .now)) {
    WorkoutLiveActivity()
} contentStates: {
    WorkoutActivityAttributes.ContentState(
        name: "Push A", setsDone: 4, setsTotal: 15, next: "Bench Press 185 × 8", nextExerciseID: "barbell-bench-press",
        restEndsAt: .now.addingTimeInterval(90), restSeconds: 120)
}
