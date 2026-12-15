import DesignSystem
import Store
import SwiftUI
import Training

/// A set's options, on a long press of its row, as an iOS menu: change it,
/// make it a warm-up or a working set, undo its check, move it, delete it.
/// Keep holding and drag instead, and the set moves where you drop it.
/// It reads the set only in its body, which runs when the menu opens, so a
/// row costs nothing for its menu while the table draws.
struct SetMenu: View {
    struct Actions {
        let edit: () -> Void
        /// Warm-up to working set, or the other way.
        let switchType: () -> Void
        let markNotDone: () -> Void
        let move: (_ offset: Int) -> Void
        let delete: () -> Void
    }

    let set: WorkoutSet
    let actions: Actions

    var body: some View {
        let sets = set.exercise?.orderedSets ?? []
        let isWarmup = set.type == .warmup
        let isFirst = sets.first?.id == set.id
        let isLast = sets.last?.id == set.id
        Section {
            Button("Change weight and reps", glyph: "slider.horizontal.3", action: actions.edit)
            if isWarmup {
                Button("Make it a working set", glyph: "flame", action: actions.switchType)
            } else {
                Button("Make it a warm-up", glyph: "thermometer.low", action: actions.switchType)
            }
            if set.isLogged {
                Button("Mark as not done", glyph: "arrow.uturn.backward", action: actions.markNotDone)
            }
        }
        Section {
            Button("Move up", glyph: "arrow.up") { actions.move(-1) }.disabled(isFirst)
            Button("Move down", glyph: "arrow.down") { actions.move(1) }.disabled(isLast)
        }
        Button("Delete set", glyph: "trash", role: .destructive, action: actions.delete)
    }
}
