import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

/// The workout's one button. The ✓ logs the set, with the rest draining as a
/// ring round it. Once there's no set to log it is Finish or Add, which open
/// the app, because both need more than one tap.
struct LiveAction: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    private static let ring: CGFloat = 60

    var body: some View {
        switch phase {
        case .resting(let span):
            LogCircle(state: state)
                .frame(width: Self.ring, height: Self.ring)
                .background { RestRing(span: span, size: Self.ring).accessibilityHidden(true) }
        case .restOver:
            LogCircle(state: state)
                .frame(width: Self.ring, height: Self.ring)
                .background { FullRing(size: Self.ring).accessibilityHidden(true) }
        case .ready: LogCircle(state: state)
        case .allLogged: link(Text("Finish")).accessibilityLabel(Text("Finish in Topset"))
        case .empty: link(Text("Add")).accessibilityLabel(Text("Add an exercise"))
        }
    }

    private func link(_ title: Text) -> some View {
        Link(destination: DeepLink.workout.url ?? URL(filePath: "/")) {
            title
                .font(.topsetCallout.weight(.semibold))
                .padding(.horizontal, Space.s5)
                .frame(minHeight: HitTarget.min)
                .foregroundStyle(Palette.onAccent)
                .background(Palette.accent, in: .capsule)
        }
    }
}

/// The round ✓: Log set N, run by an intent in the app, so it works from
/// the Lock Screen. One control, as Apple advises for a Live Activity. A set
/// with no weight or reps yet shows a pencil instead: a tap there opens the
/// app, as anywhere on the activity does.
struct LogCircle: View {
    let state: WorkoutActivityAttributes.ContentState

    var body: some View {
        if state.canLog {
            Button(intent: LogNextSetIntent()) { symbol("checkmark") }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: state.logTitle))
        } else {
            symbol("pencil").accessibilityLabel(Text("Type the set in Topset"))
        }
    }

    private func symbol(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 18, weight: .bold))
            .frame(width: HitTarget.min, height: HitTarget.min)
            .foregroundStyle(Palette.onAccent)
            .background(Palette.accent, in: .circle)
    }
}

/// The next exercise's drawing, or the Stack mark.
struct LiveIcon: View {
    let exerciseID: String?
    let size: CGFloat

    var body: some View {
        if let exerciseID, !exerciseID.isEmpty {
            ExerciseIcon(exerciseID, size: size)
        } else {
            StackMark(size: size)
        }
    }
}
