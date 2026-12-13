import DesignSystem
import Store
import SwiftUI

/// Superset with… and Edit superset, one sheet: the lifts in the order
/// they're done (drag to reorder, the letters follow), lifts not started yet
/// to add (three or more makes a giant set), the rest after each round, and
/// whether the program changes too. Editing adds Ungroup.
struct SupersetSheet: View {
    struct Choice {
        let lifts: [WorkoutExercise]
        let restSeconds: Int
        let fromNowOn: Bool
    }

    let isEditing: Bool
    /// Lifts not started yet and on their own, which can join.
    let candidates: [WorkoutExercise]
    /// Every lift is in the running program, so "From now on" can save it.
    let canReachProgram: Bool
    let onAddFromCatalog: (CatalogExercise) -> WorkoutExercise
    let onDone: (Choice) -> Void
    let onUngroup: (_ fromNowOn: Bool) -> Void

    @State private var lifts: [WorkoutExercise]
    @State private var restSeconds: Int
    @State private var fromNowOn = false
    @State private var pickingFromCatalog = false
    @Environment(\.dismiss) private var dismiss

    static let restChoices = [30, 60, 90, 120, 180]

    init(
        lifts: [WorkoutExercise], isEditing: Bool, candidates: [WorkoutExercise], restSeconds: Int,
        canReachProgram: Bool, onAddFromCatalog: @escaping (CatalogExercise) -> WorkoutExercise,
        onDone: @escaping (Choice) -> Void, onUngroup: @escaping (_ fromNowOn: Bool) -> Void
    ) {
        _lifts = State(initialValue: lifts)
        _restSeconds = State(initialValue: restSeconds)
        self.isEditing = isEditing
        self.candidates = candidates
        self.canReachProgram = canReachProgram
        self.onAddFromCatalog = onAddFromCatalog
        self.onDone = onDone
        self.onUngroup = onUngroup
    }

    var body: some View {
        NavigationStack {
            List {
                liftsSection
                addSection
                restSection
                if canReachProgram { scopeSection }
                if isEditing { ungroupSection }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle(isEditing ? "Superset" : "Superset with…")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onDone(Choice(lifts: lifts, restSeconds: restSeconds, fromNowOn: fromNowOn))
                        dismiss()
                    }
                    .disabled(lifts.count < 2)
                }
            }
            .sheet(isPresented: $pickingFromCatalog) {
                ExercisePicker { exercise in
                    lifts.append(onAddFromCatalog(exercise))
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var liftsSection: some View {
        Section {
            ForEach(Array(lifts.enumerated()), id: \.element.id) { index, lift in
                row(lift, letter: SupersetSheet.letter(index))
            }
            .onMove { lifts.move(fromOffsets: $0, toOffset: $1) }
            .onDelete { lifts.remove(atOffsets: $0) }
        } header: {
            Text("Lifts, in order")
        }
    }

    private var addSection: some View {
        Section {
            ForEach(remaining) { lift in
                Button {
                    Motion.animate(.layout) { lifts.append(lift) }
                } label: {
                    Label(lift.name, glyph: "plus")
                }
            }
            Button {
                pickingFromCatalog = true
            } label: {
                Label("From all exercises", glyph: "magnifyingglass")
            }
        } header: {
            Text("Add a lift")
        } footer: {
            Text("Three or more lifts make a giant set.")
        }
    }

    private var restSection: some View {
        Section("Rest after each round") {
            Picker("Rest after each round", selection: $restSeconds) {
                ForEach(restOptions, id: \.self) { Text(verbatim: PlanText.rest($0)).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
    }

    private var scopeSection: some View {
        Section {
            Picker("Change", selection: $fromNowOn) {
                Text("Today only").tag(false)
                Text("From now on").tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        } footer: {
            Text(fromNowOn ? "Saves a new version of your program, with Undo." : "Your program stays the same.")
        }
    }

    private var ungroupSection: some View {
        Section {
            Button("Ungroup", role: .destructive) {
                onUngroup(fromNowOn)
                dismiss()
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func row(_ lift: WorkoutExercise, letter: String) -> some View {
        HStack(spacing: Space.s3) {
            Text(verbatim: letter)
                .font(.caption.weight(.bold))
                .foregroundStyle(Palette.onAccent)
                .frame(width: 22, height: 22)
                .background(Palette.accent, in: .circle)
                .accessibilityHidden(true)
            ExerciseIcon(lift.exerciseID, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(lift.name).font(.topsetHeadline).foregroundStyle(Palette.ink).lineLimit(1)
                Text(verbatim: lift.planText).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// Lifts that can still join: not chosen yet.
    private var remaining: [WorkoutExercise] {
        let chosen = Set(lifts.map(\.id))
        return candidates.filter { !chosen.contains($0.id) }
    }

    private var restOptions: [Int] {
        Self.restChoices.contains(restSeconds) ? Self.restChoices : (Self.restChoices + [restSeconds]).sorted()
    }

    /// "A", "B", "C" by place.
    static func letter(_ index: Int) -> String {
        SupersetOrder.letters[min(max(index, 0), SupersetOrder.letters.count - 1)]
    }
}
