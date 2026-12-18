import DesignSystem
import Store
import SwiftUI
import Training

/// Everything you can do to one exercise mid-workout, behind its ⋯ button
/// and its long press, kept short and flat, with no menu inside it: History,
/// Note and Swap in a row on top; How to do it, when the catalog has form
/// cues for the lift; Why this weight, when Topset has a reason for today's
/// load, Warm-up, and Add weight or Bodyweight only on a
/// bodyweight lift; Superset with… and Change from now on; then Skip the rest
/// and Remove. Add set isn't here: the page has its own, under the sets.
/// Lifts reorder by dragging their tiles in the strip. Ask your AI isn't
/// here: the live workout has one, in its top bar.
struct ExerciseMenu: View {
    struct Actions {
        let history: () -> Void
        /// Opens the lift's form cues.
        let howTo: () -> Void
        /// Opens why today's load is what it is.
        let why: () -> Void
        let warmUp: () -> Void
        let swap: () -> Void
        let note: () -> Void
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
    /// Whether the catalog has form cues for the lift.
    var hasCues = false
    let actions: Actions

    var body: some View {
        ControlGroup {
            Button("History", systemImage: "clock.arrow.circlepath", action: actions.history)
            Button(hasNote ? "Edit note" : "Note", systemImage: "note.text", action: actions.note)
            Button("Swap", systemImage: "arrow.left.arrow.right", action: actions.swap)
                .disabled(!canSwap)
        }
        .controlGroupStyle(.compactMenu)
        Section {
            if hasCues {
                Button("How to do it", systemImage: "list.bullet", action: actions.howTo)
            }
            if hasWhy {
                Button("Why this weight", systemImage: "info.circle", action: actions.why)
            }
            if warmsUp {
                Button(action: actions.warmUp) {
                    Label("Warm-up", systemImage: "flame")
                    if warmUps > 0 { Text(warmUps == 1 ? "1 set" : "\(warmUps) sets") }
                }
            }
            LoadSwitch(mode: loadMode, onChange: actions.addsWeight)
        }
        Section {
            if canSuperset {
                Button("Superset with…", systemImage: "link", action: actions.superset)
            }
            if inProgram {
                Button("Change from now on", systemImage: "square.and.pencil", action: actions.changeFromNowOn)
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

extension ExerciseMenu {
    /// A deadlift whose next working load sits under the lifter's plate
    /// height (135 lb, 60 kg in a standard gym): the bar has to be raised to
    /// start where full plates would.
    static func onBlocks(_ entry: WorkoutProgress.Entry, gym: GymInput) -> Bool {
        let exercise = entry.exercise
        guard let lift = Catalog.exercise(exercise.exerciseID), lift.loadingType == .barbell,
            WarmUps.startsFromFloor(id: lift.id, movementPattern: lift.movementPattern ?? "", loadingType: .barbell),
            let load = entry.sets.first(where: { !$0.isLogged && $0.type != .warmup })?.loadLb ?? exercise.targetLoadLb
        else { return false }
        return WarmUps.onBlocks(loadLb: load, fromFloor: true, gym: gym)
    }
}

/// A few parts that explain, from the lift's ⋯ menu. Why this weight: a
/// titled part for each thing behind today's load, each with what it means
/// and what to do. How to do it: the lift's form cues, one line each.
/// Explains only, so it has a close button and no Done.
struct ExplainSheet: View {
    let title: LocalizedStringKey
    let parts: [WhyThisWeight.Part]
    @Environment(\.dismiss) private var dismiss

    init(title: LocalizedStringKey, parts: [WhyThisWeight.Part]) {
        self.title = title
        self.parts = parts
    }

    /// Plain lines with no titles, such as form cues.
    init(title: LocalizedStringKey, lines: [String]) {
        self.init(title: title, parts: lines.map { WhyThisWeight.Part(title: $0) })
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.s4) {
                    ForEach(parts, id: \.self) { part in
                        if part.reason == nil, part.detail == nil {
                            Text(verbatim: part.title).font(.topsetBody).foregroundStyle(Palette.ink)
                        } else {
                            explained(part)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Space.s5)
                .padding(.top, Space.s2)
            }
            .background(Palette.bg)
            .navigationTitle(Text(title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    /// The state as a headline, today's line under it, then what it means.
    private func explained(_ part: WhyThisWeight.Part) -> some View {
        VStack(alignment: .leading, spacing: Space.s1) {
            Text(verbatim: part.title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            if let reason = part.reason {
                Text(verbatim: reason).font(.topsetBody).foregroundStyle(Palette.ink)
            }
            if let detail = part.detail {
                Text(verbatim: detail).font(.topsetBody).foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .combine)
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
                Label("Add weight", systemImage: "plus.circle")
                Text("Log a belt or vest as added weight")
            }
        case .added:
            Button {
                onChange(false)
            } label: {
                Label("Bodyweight only", systemImage: "figure")
                Text("Log reps alone")
            }
        case .weight, nil:
            EmptyView()
        }
    }
}
