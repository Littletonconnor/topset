import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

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
