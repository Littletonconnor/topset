import DesignSystem
import Store
import SwiftUI

/// The glass dock at the bottom of the live workout. One thing at a time,
/// always under the thumb: the RPE pills after a working set, then the rest,
/// then the button, when there is one.
struct WorkoutDock: View {
    enum Action: Equatable {
        case addExercise
        case finish
    }

    struct Rest {
        let endsAt: Date
        let totalSeconds: Int
        let upNext: String?
    }

    let action: Action?
    let rest: Rest?
    let rpe: (label: String, onPick: (Double?) -> Void)?
    let onAction: () -> Void
    let onAdjustRest: (Int) -> Void
    let onSkipRest: () -> Void

    var body: some View {
        VStack(spacing: Space.s3) {
            if let rpe {
                RPEStrip(setLabel: rpe.label, onPick: { rpe.onPick($0) }, onSkip: { rpe.onPick(nil) })
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if let rest {
                RestDock(
                    endsAt: rest.endsAt,
                    totalSeconds: rest.totalSeconds,
                    upNext: rest.upNext,
                    onAdjust: onAdjustRest,
                    onSkip: onSkipRest
                )
                .transition(.opacity)
            } else if let action {
                primary(action).transition(.opacity)
            }
        }
        .padding(Space.s3)
        .glassEffect(.regular, in: .rect(cornerRadius: Radius.dock))
        .padding(.horizontal, Space.s2)
        .padding(.bottom, Space.s1)
        .animation(.snappy, value: rpe?.label)
        .animation(.snappy, value: rest == nil)
        .animation(.snappy, value: action)
    }

    @ViewBuilder
    private func primary(_ action: Action) -> some View {
        switch action {
        case .addExercise:
            PrimaryButton("Add an exercise", systemImage: "plus", action: onAction)
        case .finish:
            PrimaryButton("Finish workout", systemImage: "flag.checkered", action: onAction)
        }
    }
}
