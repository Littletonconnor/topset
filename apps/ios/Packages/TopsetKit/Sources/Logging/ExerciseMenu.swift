import DesignSystem
import Store
import SwiftUI
import Training

/// Everything you can do to one exercise mid-workout, behind its ⋯ button
/// and its long press, kept short: History, Note and Swap in a row on top;
/// Why this weight, when Topset has a reason for today's load; Warm-up and
/// Add set; Add weight or Bodyweight only on a bodyweight lift;
/// Program, holding Change from now on and Superset with…; then Skip the
/// rest and Remove. Lifts reorder by dragging their tiles in the strip. Ask
/// your AI isn't here: the live workout has one, in its top bar.
struct ExerciseMenu: View {
    struct Actions {
        let history: () -> Void
        /// Opens why today's load is what it is.
        let why: () -> Void
        let warmUp: () -> Void
        let swap: () -> Void
        let note: () -> Void
        let addSet: () -> Void
        /// Add weight (true) or Bodyweight only (false), on a bodyweight lift.
        let addsWeight: (Bool) -> Void
        let superset: () -> Void
        let changeFromNowOn: () -> Void
        let skip: () -> Void
        let remove: () -> Void
    }

    let hasNote: Bool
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
    /// The warm-up sets the lift has now, under "Warm-up".
    var warmUps = 0
    /// Whether Topset can say why today's load is what it is.
    var hasWhy = false
    let actions: Actions

    var body: some View {
        ControlGroup {
            Button("History", glyph: "clock.arrow.circlepath", action: actions.history)
            Button(hasNote ? "Edit note" : "Note", glyph: "note.text", action: actions.note)
            Button("Swap", glyph: "arrow.left.arrow.right", action: actions.swap)
                .disabled(!canSwap)
        }
        .controlGroupStyle(.compactMenu)
        Section {
            if hasWhy {
                Button("Why this weight", glyph: "info.circle", action: actions.why)
            }
            if warmsUp {
                Button(action: actions.warmUp) {
                    Label("Warm-up", glyph: "flame")
                    if warmUps > 0 { Text(warmUps == 1 ? "1 set" : "\(warmUps) sets") }
                }
            }
            Button("Add set", glyph: "plus", action: actions.addSet)
            LoadSwitch(mode: loadMode, onChange: actions.addsWeight)
        }
        if inProgram || canSuperset {
            Section {
                Menu {
                    if inProgram {
                        Button(action: actions.changeFromNowOn) {
                            Label("Change from now on", glyph: "square.and.pencil")
                            Text("Sets, reps and weight in your program")
                        }
                    }
                    if canSuperset {
                        Button("Superset with…", glyph: "link", action: actions.superset)
                    }
                } label: {
                    Label("Program", glyph: "list.bullet.rectangle")
                    Text(programSubtitle)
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

    /// "Change from now on, superset", naming what Program holds.
    private var programSubtitle: String {
        switch (inProgram, canSuperset) {
        case (true, true): String(localized: "Change from now on, superset")
        case (true, false): String(localized: "Change from now on")
        default: String(localized: "Superset with another lift")
        }
    }
}

extension ExerciseMenu {
    /// What Why this weight says, in order: "Finding its weight" or "Settling
    /// in" while Topset learns the lift, then the target's reason. Nil when
    /// there's nothing to say, and then the menu has no Why this weight.
    static func why(_ calibration: CalibrationState?, reason: String?) -> [String]? {
        let lines = [calibration.flatMap(WorkoutSummaryText.calibration), reason].compactMap(\.self)
        return lines.isEmpty ? nil : lines
    }
}

/// Why today's load is what it is, from the lift's ⋯ menu: whether Topset is
/// still finding its weight, then the target's reason ("Hit 8, 8, 8. Adding
/// 5 lb."). Explains only, so it has a close button and no Done.
struct WhyWeightSheet: View {
    let lines: [String]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: Space.s3) {
                ForEach(lines, id: \.self) { line in
                    Text(verbatim: line).font(.topsetBody).foregroundStyle(Palette.ink)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(.horizontal, Space.s5)
            .padding(.top, Space.s2)
            .background(Palette.bg)
            .navigationTitle(Text("Why this weight"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents([.fraction(0.3), .medium])
        .presentationDragIndicator(.visible)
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
