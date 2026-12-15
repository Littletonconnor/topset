import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Sets, reps, weight, rest and target effort for one exercise in a plan.
/// Numbers are typed on the number pad; rest and effort are pickers.
struct SlotEditorSheet: View {
    let dayName: String
    /// What saving does, after "Was 3 × 8–10 · 185 lb."
    var changeNote = String(localized: "Changes show in the review before you save.")
    let onSave: (Prescription) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State var draft: Prescription
    let original: Prescription

    init(
        prescription: Prescription, dayName: String, changeNote: String? = nil,
        onSave: @escaping (Prescription) -> Void
    ) {
        original = prescription
        self.dayName = dayName
        if let changeNote { self.changeNote = changeNote }
        self.onSave = onSave
        _draft = State(initialValue: prescription)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SlotHeader(prescription: original, line: "Was \(PlanText.line(original))", last: lastTime)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                prescriptionSection
                effortSection
            }
            .navigationTitle("Sets and reps")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        onSave(draft)
                        dismiss()
                    } label: {
                        Image(glyph: "checkmark")
                    }
                    .accessibilityLabel(Text("Save"))
                    .disabled(draft == original)
                }
            }
            .cue(.selection, trigger: draft)
        }
        .presentationDetents([.large])
    }

    private var prescriptionSection: some View {
        Section {
            NumberField("Sets", count: $draft.sets, in: 1...10)
            MeasureRows(target: $draft.target, scale: exercise?.scale ?? .short)
            if draft.reps != nil {
                NumberField("Reps from", value: repsMin, unit: nil, in: 1...30)
                NumberField("Reps to", value: repsMax, unit: nil, in: 1...30)
            }
        } header: {
            SectionLabel("Prescription")
        } footer: {
            if let note = rangeNote { Text(note) }
        }
    }

    /// Rest, target effort and an optional starting weight.
    private var effortSection: some View {
        Section {
            Picker("Rest", selection: rest) {
                ForEach(Self.rests(including: rest.wrappedValue), id: \.self) {
                    Text(verbatim: PlanText.rest($0)).tag($0)
                }
            }
            .tint(Palette.ink2)
            Picker("Target effort (RPE)", selection: rpe) {
                Text("Off").tag(Double?.none)
                ForEach([6.0, 7.0, 8.0, 9.0, 10.0], id: \.self) {
                    Text(verbatim: decimalText($0)).tag(Double?.some($0))
                }
            }
            .tint(Palette.ink2)
            if takesLoad {
                Toggle(loadToggleTitle, isOn: hasLoad).tint(Palette.accent)
            }
            if takesLoad, hasLoad.wrappedValue {
                NumberField(
                    loadFieldTitle, value: load, unit: WeightUnit.current.symbol,
                    scale: WeightUnit.current.fromPounds(1),
                    in: 0...1500)
            }
        } header: {
            SectionLabel("Rest and effort")
        } footer: {
            Text(verbatim: footer)
        }
    }

    /// What RPE means, then what saving does once something changed.
    private var footer: String {
        let rpe = String(localized: "RPE 8 means about 2 reps left in the tank.")
        return draft == original ? rpe : "\(rpe) \(changeNote)"
    }

    /// "Monday · last 185 × 8 @ 8", from the lifter's own history.
    private var lastTime: String? {
        ExerciseStatsQuery.stats(for: draft.exerciseID, in: context)
            .flatMap { Prefill.lastTimeText($0.lastSets) }
            .map { "\(dayName) · last \($0)" }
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

    /// Common rests, plus the current one if it is not among them.
    static func rests(including current: Int) -> [Int] {
        Set([30, 45, 60, 90, 120, 150, 180, 240, 300, current]).sorted()
    }

    private var rest: Binding<Int> {
        Binding(
            get: { draft.restSeconds ?? Catalog.defaultRest(draft.exerciseID) },
            set: { draft.restSeconds = $0 }
        )
    }

    private var rpe: Binding<Double?> {
        Binding(
            get: { draft.rpe?.max },
            set: { value in draft.rpe = value.map { WireRange(min: $0, max: $0) } }
        )
    }
}
