import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

/// The set that comes next, under the rest: the lift's drawing, which set,
/// its figure, and a round ✓ that logs it without unlocking. Grouped in an
/// inset rounded shape, as Apple advises for a block inside a Live
/// Activity. Once the rest is over it turns blue: that's the cue.
struct NextCard: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase
    var radius: CGFloat = 14

    private var isUp: Bool {
        if case .restOver = phase { return true }
        return false
    }

    var body: some View {
        HStack(spacing: Space.s2) {
            LiveIcon(exerciseID: state.next?.exerciseID, size: 36)
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: heading)
                    .font(.topsetFootnote.weight(.semibold))
                    .foregroundStyle(isUp ? Palette.ink : Palette.ink2)
                Text(verbatim: state.next?.figure ?? "").font(.liveFigure).foregroundStyle(Palette.ink)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            Spacer(minLength: 0)
            LogCircle(state: state, size: HitTarget.min)
        }
        .padding(.vertical, 10)
        .padding(.leading, 12)
        .padding(.trailing, 10)
        .background(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(isUp ? Palette.accentText.opacity(0.18) : Palette.surface1)
                .stroke(isUp ? Palette.accentText : .clear, lineWidth: 1.5)
        )
    }

    /// "Next · Bench Press, set 3 of 4" while resting; the set alone once it's up.
    private var heading: String {
        guard let next = state.next else { return state.name }
        return isUp ? next.heading : String(localized: "Next · \(next.heading)")
    }
}

/// The round ✓: Log set N, run by an intent in the app, so it works from
/// the Lock Screen. One control, as Apple advises for a Live Activity.
struct LogCircle: View {
    let state: WorkoutActivityAttributes.ContentState
    let size: CGFloat

    var body: some View {
        Button(intent: LogNextSetIntent()) {
            Image(systemName: "checkmark")
                .font(.system(size: size * 0.4, weight: .bold))
                .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.onAccent)
        .background(Palette.accent, in: .circle)
        .accessibilityLabel(Text(verbatim: state.logTitle))
    }
}
