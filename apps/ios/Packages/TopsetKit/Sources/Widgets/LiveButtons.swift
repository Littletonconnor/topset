import Activities
import AppIntents
import DesignSystem
import SwiftUI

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

/// The sets done as a ring, for the Dynamic Island.
struct SetsRing: View {
    let state: WorkoutActivityAttributes.ContentState
    let size: CGFloat

    var body: some View {
        if state.isEmpty {
            StackMark(size: size)
        } else {
            CountRing(done: state.setsDone, total: state.setsTotal, size: size)
                .accessibilityLabel(Text(verbatim: state.progressText))
        }
    }
}
