import DesignSystem
import Store
import SwiftUI
import Training

/// Everything you can do to one exercise mid-workout, behind its ⋯ button
/// and its long press: look back, warm-ups, swap, note, add sets, add weight to a
/// bodyweight lift or take it off, superset it with
/// another lift, reorder, change it from now on, ask your AI, skip or remove. The same items in both places,
/// as iOS menus do.
struct ExerciseMenu: View {
    struct Actions {
        let history: () -> Void
        let warmUp: () -> Void
        let swap: () -> Void
        let note: () -> Void
        let addSet: (_ warmup: Bool) -> Void
        /// Add weight (true) or Bodyweight only (false), on a bodyweight lift.
        let addsWeight: (Bool) -> Void
        let superset: () -> Void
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
    /// Another lift on its own and not started yet, to pair it with.
    let canSuperset: Bool
    /// How a bodyweight lift logs its weight, so the menu can switch it; nil
    /// on a lift that always logs a weight.
    var loadMode: LoadMode?
    /// Whether the lift takes a weight, so warm-ups make sense.
    var warmsUp = false
    /// The warm-up sets the lift has now, beside "Warm-up".
    var warmUps = 0
    let actions: Actions

    var body: some View {
        Section {
            Button("History", glyph: "clock.arrow.circlepath", action: actions.history)
            if warmsUp {
                Button(action: actions.warmUp) {
                    Label("Warm-up", glyph: "flame")
                    if warmUps > 0 { Text(warmUps == 1 ? "1 set" : "\(warmUps) sets") }
                }
            }
            Button("Swap exercise", glyph: "arrow.left.arrow.right", action: actions.swap)
                .disabled(!canSwap)
            Button(hasNote ? "Edit note" : "Add note", glyph: "note.text", action: actions.note)
        }
        Section {
            Button("Add set", glyph: "plus") { actions.addSet(false) }
            Button("Add warm-up set", glyph: "thermometer.low") { actions.addSet(true) }
            LoadSwitch(mode: loadMode, onChange: actions.addsWeight)
            if canSuperset {
                Button("Superset with…", glyph: "link", action: actions.superset)
            }
            Button("Move up", glyph: "arrow.up") { actions.move(-1) }.disabled(isFirst)
            Button("Move down", glyph: "arrow.down") { actions.move(1) }.disabled(isLast)
        }
        if inProgram {
            Section {
                Button(action: actions.changeFromNowOn) {
                    Label("Change from now on", glyph: "square.and.pencil")
                    Text("Sets, reps and weight in your program")
                }
                Button(action: actions.ask) {
                    Label("Ask your AI", glyph: "sparkles")
                    Text("About this lift, today only")
                }
            }
        }
        Section {
            if canSkip {
                Button("Skip the rest", glyph: "forward", action: actions.skip)
            }
            Button("Remove from workout", glyph: "trash", role: .destructive, action: actions.remove)
        }
    }
}

/// Add weight on a bodyweight lift logged in reps alone; Bodyweight only on
/// one with weight added. Nothing on a lift that always logs a weight.
struct LoadSwitch: View {
    let mode: LoadMode?
    let onChange: (Bool) -> Void

    var body: some View {
        switch mode {
        case .repsOnly:
            Button {
                onChange(true)
            } label: {
                Label("Add weight", glyph: "plus.circle")
                Text("Log a belt or vest as added weight")
            }
        case .added:
            Button {
                onChange(false)
            } label: {
                Label("Bodyweight only", glyph: "figure")
                Text("Log reps alone")
            }
        case .weight, nil:
            EmptyView()
        }
    }
}
