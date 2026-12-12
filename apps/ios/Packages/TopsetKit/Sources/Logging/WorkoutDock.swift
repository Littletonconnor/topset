import DesignSystem
import Store
import SwiftUI

/// The glass dock at the bottom of the live workout. One thing at a time,
/// always under the thumb: the RPE pills after a working set, then the rest
/// in the button's place, then the button for the page you're on.
struct WorkoutDock: View {
    enum Action: Equatable {
        /// "Log set 2 · 235 × 6": logs the page's next set.
        case log(setID: String, title: String, figure: String)
        /// The page's exercise is done: go to the next one with sets left.
        case next(page: String, name: String)
        case addExercise
        case finish
    }

    struct Rest {
        let endsAt: Date
        let totalSeconds: Int
        let upNext: String?
    }

    let action: Action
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
            } else {
                primary.transition(.opacity)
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
    private var primary: some View {
        switch action {
        case .log(_, let title, let figure):
            PrimaryButton(title, systemImage: "checkmark", detail: figure, action: onAction)
        case .next(_, let name):
            PrimaryButton(String(localized: "Next"), systemImage: "arrow.right", detail: name, action: onAction)
        case .addExercise:
            PrimaryButton("Add an exercise", systemImage: "plus", action: onAction)
        case .finish:
            PrimaryButton("Finish workout", systemImage: "flag.checkered", action: onAction)
        }
    }
}
