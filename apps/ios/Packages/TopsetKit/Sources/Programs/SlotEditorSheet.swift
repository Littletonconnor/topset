import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Sets, reps, weight, rest and target effort for one exercise in a plan.
/// Numbers are typed on the number pad; rest and effort are pickers. On a day
/// of this week, a change that can last one week asks how long after ✓.
struct SlotEditorSheet: View {
    let dayName: String
    /// What saving to the program does, under the last section.
    let changeNote: String
    let onSave: (SlotEdit, HowLong) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) var context
    /// The lift's max: the plan's, else worked out from the lifter's sets as the sheet opens.
    @State var maxLb: Double?
    /// The weight the lifter's last workout sets for the next, read once as the sheet opens.
    @State var nextLb: Double?
    /// "Monday · last 185 × 8 @ 8", from the lifter's own history, read once as the sheet opens.
    @State private var lastTime: String?
    @State var edit: SlotEdit
    @State private var asksHowLong = false

    init(
        _ edit: SlotEdit, dayName: String, changeNote: String, onSave: @escaping (SlotEdit, HowLong) -> Void
    ) {
        self.dayName = dayName
        self.changeNote = changeNote
        self.onSave = onSave
        _edit = State(initialValue: edit)
    }

    /// A change to the program alone, with nothing to ask.
    init(
        prescription: Prescription, dayName: String,
        changeNote: String = String(localized: "Changes show in the review before you save."),
        onSave: @escaping (Prescription) -> Void
    ) {
        self.init(SlotEdit(prescription), dayName: dayName, changeNote: changeNote) { edit, _ in onSave(edit.draft) }
    }

    var original: Prescription { edit.planned }

    var draft: Prescription {
        get { edit.draft }
        nonmutating set { edit.draft = newValue }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SlotHeader(
                        prescription: original, line: "Now \(PlanText.line(edit.week?.shown ?? original))",
                        last: lastTime)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                sections
            }
            .navigationTitle("Sets and reps")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm, action: save) {
                        Image(systemName: "checkmark")
                    }
                    .accessibilityLabel(Text("Save"))
                    .disabled(edit.thisWeek == nil && edit.fromNowOn == nil)
                    .asksHowLong(isPresented: $asksHowLong, in: .programDay) { finish($0) }
                }
            }
            .cue(.selection, trigger: edit)
            .onAppear {
                findMax()
                lastTime = ExerciseStatsQuery.stats(for: original.exerciseID, in: context)
                    .flatMap { Prefill.lastTimeText($0.lastSets) }
                    .map { "\(dayName) · last \($0)" }
            }
            .onChange(of: keepsStyle) { _, keeps in draft = Self.clearingStyle(draft, takes: keeps) }
        }
        .presentationDetents([.large])
        .interactiveDismissDisabled(edit.isChanged)
    }

    /// Asks only when both answers are possible.
    private func save() {
        guard edit.thisWeek != nil, edit.fromNowOn != nil else {
            return finish(edit.thisWeek == nil ? .fromNowOn : .once)
        }
        asksHowLong = true
    }

    private func finish(_ howLong: HowLong) {
        onSave(edit, howLong)
        dismiss()
    }

    private var prescriptionSection: some View {
        Section {
            NumberField("Sets", count: $edit.draft.sets, in: 1...10)
            if edit.isWeekOnly {
                weekWeight
            } else {
                MeasureRows(target: $edit.draft.target, scale: exercise?.scale ?? .short)
                if draft.reps != nil {
                    NumberField("Reps from", value: repsMin, unit: nil, in: 1...30)
                    NumberField("Reps to", value: repsMax, unit: nil, in: 1...30)
                }
            }
        } header: {
            SectionLabel("Sets and reps")
        } footer: {
            if edit.isWeekOnly {
                Text("This week only.")
            } else if let note = PlanText.weeksNote(original) ?? rangeNote {
                Text(verbatim: note)
            }
        }
    }

    var restPicker: some View {
        Picker("Rest", selection: $edit.draft.restSeconds) {
            Text("Your setting, \(PlanText.rest(Catalog.defaultRest(draft.exerciseID)))").tag(Int?.none)
            ForEach(Self.rests(including: draft.restSeconds), id: \.self) {
                Text(verbatim: PlanText.rest($0)).tag(Int?.some($0))
            }
        }
        .tint(Palette.ink2)
    }

    private var repsMin: Binding<Double> {
        Binding(
            get: { draft.reps?.min ?? 8 },
            set: { value in draft.reps = WireRange(min: value, max: max(value, draft.reps?.max ?? value)) }
        )
    }

    private var repsMax: Binding<Double> {
        Binding(
            get: { draft.reps?.max ?? 8 },
            set: { value in draft.reps = WireRange(min: min(value, draft.reps?.min ?? value), max: value) }
        )
    }
}

extension SlotEditorSheet {
    @ViewBuilder private var sections: some View {
        if draft.isSetBySet, !edit.isWeekOnly {
            styleSection
            eachSetSection
            eachSetWeightSection
        } else {
            prescriptionSection
            if !edit.isWeekOnly {
                if takesStyle { styleSection }
                effortSection
            }
        }
    }

    private var effort: EffortScale { .current }

    private var effortTitle: LocalizedStringKey {
        effort == .rpe ? "Target effort (RPE)" : "Target reps left"
    }

    /// Rest, target effort and an optional starting weight.
    private var effortSection: some View {
        Section {
            restPicker
            Picker(effortTitle, selection: rpe) {
                Text("Off").tag(Double?.none)
                ForEach(RPE.values, id: \.self) {
                    Text(verbatim: effort.value($0)).tag(Double?.some($0))
                }
            }
            .tint(Palette.ink2)
            loadRows
        } header: {
            InfoHeader("Rest and effort", topic: .rpe)
        } footer: {
            if let note { Text(verbatim: note) }
        }
    }

    /// Common rests, plus the current one if it is not among them.
    static func rests(including current: Int?) -> [Int] {
        Set([30, 45, 60, 90, 120, 150, 180, 240, 300] + [current].compactMap(\.self)).sorted()
    }

    private var rpe: Binding<Double?> {
        Binding(
            get: { draft.rpe?.max },
            set: { value in draft.rpe = value.map { WireRange(min: $0, max: $0) } }
        )
    }
}
