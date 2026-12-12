import DesignSystem
import Store
import SwiftUI

/// The glass dock at the bottom of the live workout. One thing at a time,
/// always under the thumb: the RPE keys after a set logged with its check,
/// riding on the rest bar; then the rest; then the button, when there is one.
struct WorkoutDock: View {
    enum Action: Equatable {
        case addExercise
        case finish
    }

    struct Rest {
        let phase: RestDock.Phase
        let upNext: String?
        let logTitle: String?
    }

    struct Handlers {
        let action: () -> Void
        let adjustRest: (Int) -> Void
        let skipRest: () -> Void
        let openRest: () -> Void
        let logNext: () -> Void
        let dismissRest: () -> Void
    }

    let action: Action?
    let rest: Rest?
    let rpe: (label: String, onPick: (Double) -> Void)?
    let handlers: Handlers

    var body: some View {
        VStack(spacing: Space.s2) {
            if let rpe {
                RPEStrip(setLabel: rpe.label, onPick: { rpe.onPick($0) })
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                if rest != nil || action != nil { Divider().overlay(Palette.separator) }
            }
            if let rest {
                RestDock(
                    phase: rest.phase,
                    upNext: rest.upNext,
                    logTitle: rest.logTitle,
                    onAdjust: handlers.adjustRest,
                    onSkip: handlers.skipRest,
                    onOpen: handlers.openRest,
                    onLogNext: handlers.logNext,
                    onDismiss: handlers.dismissRest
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
        .animation(.snappy, value: rest?.phase)
        .animation(.snappy, value: action)
    }

    @ViewBuilder
    private func primary(_ action: Action) -> some View {
        switch action {
        case .addExercise:
            PrimaryButton("Add an exercise", systemImage: "plus", action: handlers.action)
        case .finish:
            PrimaryButton("Finish workout", systemImage: "flag.checkered", action: handlers.action)
        }
    }
}
