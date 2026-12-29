import DesignSystem
import SwiftUI
import Training

/// Everything behind a superset's one ⋯: the lift you're on first, as on a
/// lift by itself, then the superset. Edit superset has the order, the lifts,
/// the rest and Ungroup; Add round is on the page; the strip moves it. A
/// press and hold on the other lift's tile has that lift's own menu.
struct SupersetMenu: View {
    struct Actions {
        /// The lifts in the superset, which Remove names.
        let liftCount: Int
        let edit: () -> Void
        let removeRound: () -> Void
        let remove: () -> Void
    }

    /// The menu of the lift you're on.
    let lift: SupersetLiftMenu
    let canRemoveRound: Bool
    let actions: Actions

    var body: some View {
        ControlGroup {
            Button("History", systemImage: "clock.arrow.circlepath", action: lift.actions.history)
            Button(lift.hasNote ? "Edit note" : "Note", systemImage: "note.text", action: lift.actions.note)
            Button("Swap", systemImage: "arrow.left.arrow.right", action: lift.actions.swap)
                .disabled(!lift.canSwap)
        }
        Section {
            Button("This hurts", systemImage: "bandage", action: lift.actions.hurts)
            LoadSwitch(mode: lift.loadMode, onChange: lift.actions.addsWeight)
        }
        Section {
            Button("Edit superset", systemImage: "slider.horizontal.3", action: actions.edit)
            Button("Remove last round", systemImage: "minus", action: actions.removeRound)
                .disabled(!canRemoveRound)
        }
        Section {
            Button("Remove \(lift.name)", systemImage: "trash", role: .destructive, action: lift.actions.remove)
            Button(
                Self.removeTitle(actions.liftCount), systemImage: "trash", role: .destructive, action: actions.remove)
        }
    }

    /// "Remove both lifts", or "Remove all 3 lifts" for a giant set.
    static func removeTitle(_ count: Int) -> String {
        count <= 2 ? String(localized: "Remove both lifts") : String(localized: "Remove all \(count) lifts")
    }
}
