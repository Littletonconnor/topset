import DesignSystem
import SwiftUI

/// What the ⋯ on a superset's own row does: edit it, add or take off a
/// round, move the lifts as one, ungroup them, or remove both (or all of a
/// giant set's).
struct SupersetMenu: View {
    struct Actions {
        /// The lifts in the superset, which Remove names.
        let liftCount: Int
        let edit: () -> Void
        let addRound: () -> Void
        let removeRound: () -> Void
        let move: (_ offset: Int) -> Void
        let ungroup: () -> Void
        let remove: () -> Void
    }

    let isFirst: Bool
    let isLast: Bool
    let canRemoveRound: Bool
    let actions: Actions

    var body: some View {
        Section {
            Button("Edit superset", systemImage: "slider.horizontal.3", action: actions.edit)
        }
        Section {
            Button("Add round", systemImage: "plus", action: actions.addRound)
            Button("Remove last round", systemImage: "minus", action: actions.removeRound)
                .disabled(!canRemoveRound)
            Button("Move up", systemImage: "arrow.up") { actions.move(-1) }.disabled(isFirst)
            Button("Move down", systemImage: "arrow.down") { actions.move(1) }.disabled(isLast)
        }
        Section {
            Button(action: actions.ungroup) {
                Label("Ungroup", systemImage: "square.split.1x2")
                Text("Back to separate lifts; logged sets stay")
            }
            Button(
                Self.removeTitle(actions.liftCount), systemImage: "trash", role: .destructive, action: actions.remove)
        }
    }

    /// "Remove both lifts", or "Remove all 3 lifts" for a giant set.
    static func removeTitle(_ count: Int) -> String {
        count <= 2 ? String(localized: "Remove both lifts") : String(localized: "Remove all \(count) lifts")
    }
}
