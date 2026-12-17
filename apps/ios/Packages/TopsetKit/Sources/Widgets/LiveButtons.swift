import Activities
import ActivityKit
import AppIntents
import DesignSystem
import SwiftUI
import WidgetKit

/// The full-width button once there's no set to log: Finish and Add an
/// exercise open the app, because both need more than one tap.
struct LiveButtons: View {
    let phase: WorkoutActivityAttributes.Phase

    var body: some View {
        switch phase {
        case .allLogged: link(String(localized: "Finish in Topset"), systemImage: "flag.checkered")
        case .empty: link(String(localized: "Add an exercise"), systemImage: "plus")
        default: EmptyView()
        }
    }

    private func link(_ title: String, systemImage: String) -> some View {
        Link(destination: DeepLink.workout.url ?? URL(filePath: "/")) {
            Label(title, systemImage: systemImage)
                .font(.topsetCallout.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: HitTarget.min)
                .foregroundStyle(Palette.onAccent)
                .background(Palette.accent, in: .capsule)
        }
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
