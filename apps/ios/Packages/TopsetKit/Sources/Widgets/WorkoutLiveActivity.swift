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
            if state.rest(at: .now) != nil {
                RestCountdown(state: state, font: .system(size: 11, weight: .heavy))
                    .foregroundStyle(Palette.accent)
                    .minimumScaleFactor(0.6)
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
        // The Lock Screen gives an activity at most 160 pt and clips the top of
        // anything taller, so the spacing stays tight.
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(alignment: .center, spacing: Space.s3) {
                LiveIcon(exerciseID: state.nextExerciseID, size: 40)
                LiveHeadline(state: state)
                Spacer(minLength: Space.s2)
                if !state.isEmpty {
                    VStack(alignment: .trailing, spacing: 0) {
                        WidgetLabel(text: state.rest(at: .now) == nil ? "Sets" : "Rest")
                        RestCountdown(state: state, font: .numberLarge).foregroundStyle(Palette.accent)
                    }
                }
            }
            if !state.isEmpty {
                Gauge(value: Double(min(state.setsDone, state.setsTotal)), in: 0...Double(state.setsTotal)) {
                    Text(verbatim: state.progressText)
                }
                .gaugeStyle(.linearCapacity)
                .tint(Palette.accent)
                .labelsHidden()
            }
            LiveButtons(state: state)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
    }
}

/// "PUSH A · 4 OF 15 SETS" over "Next: Bench Press 185 × 8".
struct LiveHeadline: View {
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            WidgetLabel(text: state.isEmpty ? state.name : "\(state.name) · \(state.progressText)")
            Text(verbatim: headline)
                .font(.topsetHeadline)
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var headline: String {
        if state.isEmpty { return "Add an exercise to start" }
        return state.next.map { "Next: \($0)" } ?? "Every set logged"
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
            } else if !state.isEmpty {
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
