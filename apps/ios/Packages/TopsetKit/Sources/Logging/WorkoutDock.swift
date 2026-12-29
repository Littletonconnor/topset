import DesignSystem
import Store
import SwiftUI

/// What floats at the bottom of the live workout, one thing at a time and
/// always under the thumb: the rest island between sets, or the button, when
/// there is one. RPE is asked in the logged set's own row, not here.
struct WorkoutDock: View {
    enum Action: Equatable {
        case addExercise
        case finish
    }

    struct Rest {
        let phase: RestDock.Phase
        let upNext: UpNext?
        let logTitle: String?
        let nextIsHere: Bool
    }

    struct Handlers {
        let action: () -> Void
        let addRest: () -> Void
        let skipRest: () -> Void
        let openRest: () -> Void
        let logNext: () -> Void
        let dismissRest: () -> Void
    }

    let action: Action?
    let rest: Rest?
    @Binding var restTucked: Bool
    let handlers: Handlers

    var body: some View {
        Group {
            if let rest {
                RestDock(
                    phase: rest.phase,
                    upNext: rest.upNext,
                    logTitle: rest.logTitle,
                    nextIsHere: rest.nextIsHere,
                    tucked: $restTucked,
                    onAdd: handlers.addRest,
                    onSkip: handlers.skipRest,
                    onOpen: handlers.openRest,
                    onLogNext: handlers.logNext,
                    onDismiss: handlers.dismissRest
                )
                .padding(.bottom, Space.s2)
                .motionTransition(.slide(.bottom))
            } else if let action {
                primary(action)
                    .padding(Space.s3)
                    .glassEffect(.regular, in: .rect(cornerRadius: Radius.dock))
                    .padding(.horizontal, Space.s2)
                    .padding(.bottom, Space.s1)
                    .motionTransition(.fade)
            }
        }
        .motion(.layout, value: rest?.phase)
        .motion(.layout, value: action)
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
