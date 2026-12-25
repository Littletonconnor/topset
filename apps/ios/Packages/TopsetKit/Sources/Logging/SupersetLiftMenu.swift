import DesignSystem
import SwiftUI
import Training

/// What the ⋯ on one lift inside a superset does: look back, swap, say it hurts, note,
/// change its turn in the round, take it out, or remove it.
struct SupersetLiftMenu: View {
    struct Actions {
        let history: () -> Void
        let swap: () -> Void
        /// Opens where it hurts, and the lift to do instead.
        let hurts: () -> Void
        let note: () -> Void
        /// Add weight (true) or Bodyweight only (false), on a bodyweight lift.
        let addsWeight: (Bool) -> Void
        let moveInside: (_ offset: Int) -> Void
        let takeOut: () -> Void
        let remove: () -> Void
    }

    let name: String
    let hasNote: Bool
    let canSwap: Bool
    /// Its place in the superset, from 0, and how many lifts it has.
    let index: Int
    let count: Int
    /// How a bodyweight lift logs its weight; nil on a lift that always logs one.
    var loadMode: LoadMode?
    let actions: Actions

    var body: some View {
        Section {
            Button("History", systemImage: "clock.arrow.circlepath", action: actions.history)
            Button("Swap exercise", systemImage: "arrow.left.arrow.right", action: actions.swap)
                .disabled(!canSwap)
            Button("This hurts", systemImage: "bandage", action: actions.hurts)
            Button(hasNote ? "Edit note" : "Add note", systemImage: "note.text", action: actions.note)
            LoadSwitch(mode: loadMode, onChange: actions.addsWeight)
        }
        Section {
            if count == 2 {
                Button(index == 0 ? "Do it second" : "Do it first", systemImage: "arrow.up.arrow.down") {
                    actions.moveInside(index == 0 ? 1 : -1)
                }
            } else {
                Button("Earlier in the round", systemImage: "arrow.up") { actions.moveInside(-1) }
                    .disabled(index == 0)
                Button("Later in the round", systemImage: "arrow.down") { actions.moveInside(1) }
                    .disabled(index == count - 1)
            }
            Button(action: actions.takeOut) {
                Label("Take out of superset", systemImage: "minus.circle")
                Text("Stays in the workout on its own")
            }
        }
        Section {
            Button("Remove from workout", systemImage: "trash", role: .destructive, action: actions.remove)
        }
    }
}
