import DesignSystem
import SwiftUI

/// What the ⋯ on a superset's own row does: edit it, add or take off a
/// round, move the lifts as one, ungroup them, or remove them all.
struct SupersetMenu: View {
    struct Actions {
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
            Button("Edit superset", glyph: "slider.horizontal.3", action: actions.edit)
        }
        Section {
            Button("Add round", glyph: "plus", action: actions.addRound)
            Button("Remove last round", glyph: "minus", action: actions.removeRound)
                .disabled(!canRemoveRound)
            Button("Move up", glyph: "arrow.up") { actions.move(-1) }.disabled(isFirst)
            Button("Move down", glyph: "arrow.down") { actions.move(1) }.disabled(isLast)
        }
        Section {
            Button(action: actions.ungroup) {
                Label("Ungroup", glyph: "square.split.1x2")
                Text("Back to separate lifts; logged sets stay")
            }
            Button("Remove all lifts", glyph: "trash", role: .destructive, action: actions.remove)
        }
    }
}
