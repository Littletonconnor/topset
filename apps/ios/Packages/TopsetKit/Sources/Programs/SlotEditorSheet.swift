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
    @State private var draft: Prescription
    private let original: Prescription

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

    private var prescriptionSection: some View {
        Section {
            NumberField("Sets", count: $draft.sets, in: 1...10)
            if draft.reps != nil {
                NumberField("Reps from", value: repsMin, unit: nil, in: 1...30)
                NumberField("Reps to", value: repsMax, unit: nil, in: 1...30)
            }
        } header: {
            SectionLabel("Prescription")
        } footer: {
            if draft.reps != nil {
                Text("A range: add weight when every set reaches the top.")
            }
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
            Toggle(isBodyweight ? "Add weight" : "Set a starting weight", isOn: hasLoad).tint(Palette.accent)
            if hasLoad.wrappedValue {
                NumberField(
                    isBodyweight ? "Added" : "Weight", value: load, unit: WeightUnit.current.symbol,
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

extension SlotEditorSheet {
    /// A starting weight, or on a bodyweight lift the weight added with a
    /// belt or vest; off, a bodyweight lift logs reps alone.
    fileprivate var hasLoad: Binding<Bool> {
        Binding(
            get: {
                switch draft.target {
                case .load: true
                case .bodyweight(let added): added != nil
                case .time(_, _, let load), .distance(_, _, let load, _): load != nil
                case .assisted: true
                case .percentOfE1RM, .rpe: false
                }
            },
            set: { on in
                if isBodyweight {
                    draft.target = .bodyweight(addedLb: on ? original.target.loadLb ?? 0 : nil)
                    return
                }
                let lb =
                    original.target.loadLb
                    ?? Loads.snap(
                        WeightUnit.current.bars[0], loadingType: loadingType, gym: WeightUnit.current.standardGym)
                draft.target = on ? .load(lb: lb) : .rpe
            }
        )
    }

    fileprivate var loadingType: LoadingType {
        Catalog.exercise(draft.exerciseID)?.loadingType ?? .barbell
    }

    /// Push-ups, pull-ups, dips: weight is what's added to bodyweight.
    fileprivate var isBodyweight: Bool { loadingType == .bodyweight }

    fileprivate var load: Binding<Double> {
        Binding(
            get: { draft.target.loadLb ?? 0 },
            set: { draft.target = isBodyweight ? .bodyweight(addedLb: $0) : .load(lb: $0) }
        )
    }
}
