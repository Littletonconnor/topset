import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

/// The one button. Log set runs an intent in the app, which writes the set,
/// starts the rest and updates this activity. Finishing and adding an
/// exercise open the app, because both need more than one tap. One control
/// only, as Apple advises for a Live Activity.
struct LiveButtons: View {
    let state: WorkoutActivityAttributes.ContentState
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        HStack(spacing: Space.s2) {
            switch phase {
            case .ready, .resting, .restOver:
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
            Label(state.logTitle, glyph: "checkmark").frame(maxWidth: .infinity, minHeight: HitTarget.min)
        }
        .tint(Palette.accent)
        .foregroundStyle(Palette.onAccent)
    }

    private func link(_ title: String, systemImage: String) -> some View {
        Link(destination: DeepLink.workout.url ?? URL(filePath: "/")) {
            Label(title, glyph: systemImage)
                .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                .foregroundStyle(Palette.onAccent)
                .background(Palette.accent, in: .capsule)
        }
    }
}

/// The next exercise's drawing in blue, or the Stack mark.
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
