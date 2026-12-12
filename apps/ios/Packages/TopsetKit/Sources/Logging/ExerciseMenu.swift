import DesignSystem
import Store
import SwiftUI

/// Everything you can do to one exercise mid-workout, behind its ⋯ button
/// and its long press: look back, swap, note, add sets, reorder, change it
/// from now on, ask your AI, skip or remove. The same items in both places,
/// as iOS menus do.
struct ExerciseMenu: View {
    struct Actions {
        let history: () -> Void
        let swap: () -> Void
        let note: () -> Void
        let addSet: (_ warmup: Bool) -> Void
        let move: (_ offset: Int) -> Void
        let changeFromNowOn: () -> Void
        let ask: () -> Void
        let skip: () -> Void
        let remove: () -> Void
    }

    let hasNote: Bool
    let isFirst: Bool
    let isLast: Bool
    /// Some sets logged and some left: Skip keeps the logged ones.
    let canSkip: Bool
    /// Working sets left to move, or nothing logged yet.
    let canSwap: Bool
    /// The lift fills a slot of the running program, so the program can change with it.
    let inProgram: Bool
    let actions: Actions

    var body: some View {
        Section {
            Button("History", systemImage: "clock.arrow.circlepath", action: actions.history)
            Button("Swap exercise", systemImage: "arrow.left.arrow.right", action: actions.swap)
                .disabled(!canSwap)
            Button(hasNote ? "Edit note" : "Add note", systemImage: "note.text", action: actions.note)
        }
        Section {
            Button("Add set", systemImage: "plus") { actions.addSet(false) }
            Button("Add warm-up set", systemImage: "thermometer.low") { actions.addSet(true) }
            Button("Move up", systemImage: "arrow.up") { actions.move(-1) }.disabled(isFirst)
            Button("Move down", systemImage: "arrow.down") { actions.move(1) }.disabled(isLast)
        }
        if inProgram {
            Section {
                Button(action: actions.changeFromNowOn) {
                    Label("Change from now on", systemImage: "square.and.pencil")
                    Text("Sets, reps and weight in your program")
                }
                Button(action: actions.ask) {
                    Label("Ask your AI", systemImage: "sparkles")
                    Text("About this lift, today only")
                }
            }
        }
        Section {
            if canSkip {
                Button("Skip the rest", systemImage: "forward", action: actions.skip)
            }
            Button("Remove from workout", systemImage: "trash", role: .destructive, action: actions.remove)
        }
    }
}
