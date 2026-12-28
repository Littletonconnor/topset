import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// Edit sets on a finished workout: every lift with its sets, each number
/// typed on the workout's own keypad. A swipe deletes a set and Add set
/// appends one. ✓ saves, and works the lift's next weight, est. max and bests
/// out again; ✕ leaves the workout as it was. Leaving the app keeps what was
/// changed for when Edit sets opens again (`KeptEdits`).
public struct EditSetsScreen: View {
    private let workout: Workout

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Query(sort: \Athlete.createdAt) private var athletes: [Athlete]
    @State private var lifts: [LiftEdit]
    @State private var typing: SetTyping?
    @State private var confirmingClose = false

    public init(workout: Workout) {
        self.workout = workout
        _lifts = State(initialValue: KeptEdits.opening(workout))
    }

    public var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                List {
                    ForEach($lifts) { $lift in
                        section($lift)
                    }
                }
                // The set being typed stays clear of the keypad.
                .onChange(of: typing?.set.id) { _, id in
                    if let id { Motion.animate(.layout) { proxy.scrollTo(id, anchor: .center) } }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Edit sets")
            .navigationSubtitle(Text(verbatim: workout.name))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { bar }
            .safeAreaBar(edge: .bottom) {
                if let typing { keypad(typing).motionTransition(.slide(.bottom)) }
            }
            .motion(.layout, value: typing?.set.id)
        }
        .environment(\.effortScale, effort)
        .interactiveDismissDisabled(isChanged)
        .onChange(of: phase) { if phase != .active { keep() } }
    }

    private var effort: EffortScale { EffortScale(athletes.first) }
    private var isChanged: Bool { WorkoutLog.isChanged(lifts) }
    /// A workout keeps at least one working set; History's Delete workout takes the last one.
    private var canSave: Bool { lifts.contains { $0.sets.contains { $0.type.isWork } } }

    @ToolbarContentBuilder private var bar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(role: .close) {
                keepTyped()
                if isChanged { confirmingClose = true } else { leave() }
            }
            .confirmationDialog(
                Text("Leave without saving?"), isPresented: $confirmingClose, titleVisibility: .visible
            ) {
                Button("Discard changes", role: .destructive, action: leave)
            }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(role: .confirm, action: save) { Image(systemName: "checkmark") }
                .accessibilityLabel(Text("Save"))
                .disabled(!canSave)
        }
    }

    private func section(_ lift: Binding<LiftEdit>) -> some View {
        let sets = lift.wrappedValue.sets
        return Section {
            ForEach(sets) { set in
                EditSetRow(
                    set: set, sets: sets, label: WorkoutProgress.label(of: set, in: sets),
                    columns: lift.wrappedValue.exercise.columns, asksRPE: asksRPE(set),
                    typing: typing?.set.id == set.id ? typing : nil
                ) { type(set, of: lift.wrappedValue.exercise, $0) }
                .listRowBackground(Palette.surface1)
            }
            .onDelete { offsets in
                typing = nil
                lift.wrappedValue.sets.remove(atOffsets: offsets)
            }
            AddSetLine(title: "Add set") {
                keepTyped()
                lift.wrappedValue.addSet()
            }
            .listRowBackground(Palette.surface1)
        } header: {
            SectionLabel(verbatim: lift.wrappedValue.exercise.name)
        }
    }

    private func asksRPE(_ set: WorkoutSet) -> Bool {
        set.type != .warmup && (set.rpe != nil || RestPolicy.asksForRPE(after: set, athlete: athletes.first))
    }

    // MARK: Typing

    private func type(_ set: WorkoutSet, of lift: WorkoutExercise, _ field: SetEntry.Field) {
        if let typing, typing.set.id == set.id {
            self.typing?.entry.focus(SetTyping.opening(field, fields: typing.fields, asksRPE: typing.asksRPE))
            return
        }
        keepTyped()
        typing = SetTyping(set, of: lift, field: field, asksRPE: asksRPE(set))
    }

    /// Puts what was typed on the copy; a number left blank keeps the set's own.
    private func keepTyped() {
        guard let typing else { return }
        self.typing = nil
        write(LiveWorkoutScreen.filled(typing.values, from: typing.set.input), to: typing.set)
    }

    /// Save on the keypad: what was typed as it stands, so RPE can be cleared.
    private func takeTyped() {
        guard let typing, typing.canLog else { return }
        self.typing = nil
        typing.set.loadInDoubt = false
        write(typing.values, to: typing.set)
    }

    private func write(_ values: SetEntry.Values, to set: WorkoutSet) {
        set.loadLb = values.loadLb
        set.reps = values.reps
        set.durationS = values.durationS
        set.distanceM = values.distanceM
        set.rpe = values.rpe
    }

    private func keypad(_ typing: SetTyping) -> some View {
        SetKeypad(
            typing: typing,
            label: lifts.first { $0.sets.contains { $0.id == typing.set.id } }
                .map { WorkoutProgress.label(of: typing.set, in: $0.sets) } ?? "",
            plates: nil,
            actions: .init(
                key: { self.typing?.entry.press($0) },
                pick: { value in
                    self.typing?.entry.pick(rpe: value)
                    if self.typing?.entry.rpe != nil { takeTyped() }
                },
                move: { self.typing?.entry.focus($0) },
                log: { takeTyped() },
                close: { keepTyped() }))
    }

    /// The number being typed counts, and its keypad stays open.
    private func keep() {
        if let typing { write(LiveWorkoutScreen.filled(typing.values, from: typing.set.input), to: typing.set) }
        if isChanged { KeptEdits(lifts, of: workout).keep() } else { KeptEdits.forget() }
    }

    private func leave() {
        KeptEdits.forget()
        dismiss()
    }

    private func save() {
        keepTyped()
        let log = WorkoutLog(context: context)
        let changed = log.save(lifts, to: workout)
        leave()
        Task { await log.refigure(changed) }
    }
}
