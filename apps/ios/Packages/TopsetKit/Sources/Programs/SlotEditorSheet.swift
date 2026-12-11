import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// Sets, reps, weight, rest and target effort for one exercise in a plan.
/// Steppers only: no keyboard between sets.
struct SlotEditorSheet: View {
    let dayName: String
    let onSave: (Prescription) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var draft: Prescription
    private let original: Prescription

    init(prescription: Prescription, dayName: String, onSave: @escaping (Prescription) -> Void) {
        original = prescription
        self.dayName = dayName
        self.onSave = onSave
        _draft = State(initialValue: prescription)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper(value: $draft.sets, in: 1...10) {
                        LabeledContent("Sets", value: "\(draft.sets)")
                    }
                    if draft.reps != nil {
                        Stepper(value: repsMin, in: 1...30) {
                            LabeledContent("Reps from", value: decimalText(draft.reps?.min ?? 0))
                        }
                        Stepper(value: repsMax, in: 1...30) {
                            LabeledContent("Reps to", value: decimalText(draft.reps?.max ?? 0))
                        }
                    }
                } header: {
                    Text("Prescription")
                } footer: {
                    if draft.reps != nil {
                        Text("A range: add weight when every set reaches the top.")
                    }
                }
                Section {
                    Toggle("Set a starting weight", isOn: hasLoad)
                    if case .load(let lb) = draft.target {
                        Stepper(value: load, in: 0...1500, step: step) {
                            LabeledContent("Weight", value: "\(poundsText(lb)) lb")
                        }
                    }
                } footer: {
                    Text(loadFooter)
                }
                Section {
                    Stepper(value: rest, in: 15...600, step: 15) {
                        LabeledContent("Rest", value: PlanText.rest(rest.wrappedValue))
                    }
                    Picker("Target effort (RPE)", selection: rpe) {
                        Text("Off").tag(Double?.none)
                        ForEach([7.0, 8.0, 9.0], id: \.self) { Text(verbatim: decimalText($0)).tag(Double?.some($0)) }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Rest and effort")
                } footer: {
                    Text("RPE 8 means about 2 reps left in the tank.")
                }
                if draft != original {
                    Section {
                        Text(verbatim: "Was \(PlanText.line(original)). Changes show in the review before you save.")
                            .font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2)
                    }
                }
            }
            .navigationTitle(Text(verbatim: Catalog.name(draft.exerciseID)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(draft)
                        dismiss()
                    }
                    .disabled(draft == original)
                }
            }
            .sensoryFeedback(.selection, trigger: draft)
        }
        .presentationDetents([.large])
    }

    private var loadFooter: String {
        let last = ExerciseStatsQuery.stats(for: draft.exerciseID, in: context).flatMap {
            Prefill.lastTimeText($0.lastSets)
        }
        let base = "Off: pick a weight that lands the target effort."
        return last.map { "\(dayName) · last \($0). \(base)" } ?? base
    }

    /// The smallest jump for the exercise's equipment.
    private var step: Double {
        Loads.step(for: Catalog.exercise(draft.exerciseID)?.loadingType ?? .barbell)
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

    private var hasLoad: Binding<Bool> {
        Binding(
            get: { if case .load = draft.target { true } else { false } },
            set: { on in
                let lb = original.target.loadLb ?? Loads.snap(45, loadingType: loadingType)
                draft.target = on ? .load(lb: lb) : .rpe
            }
        )
    }

    private var loadingType: LoadingType {
        Catalog.exercise(draft.exerciseID)?.loadingType ?? .barbell
    }

    private var load: Binding<Double> {
        Binding(
            get: { draft.target.loadLb ?? 0 },
            set: { draft.target = .load(lb: $0) }
        )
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
