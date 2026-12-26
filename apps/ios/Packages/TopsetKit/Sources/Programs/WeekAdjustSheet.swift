import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI
import Training

/// "Change this week only": fewer or more sets, or another weight, for one
/// exercise in this week's session. The plan stays as it is.
struct WeekAdjustSheet: View {
    /// The exercise as this week has it now.
    let prescription: Prescription
    let week: Int
    let onSave: ([AdjustOp]) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var setsDelta = 0
    /// The weight picked, in pounds; nil until it moves.
    @State private var loadLb: Double?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SlotHeader(prescription: prescription, line: "Now \(PlanText.line(prescription))")
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                Section {
                    Stepper(value: $setsDelta, in: -min(3, prescription.sets - 1)...2) {
                        LabeledContent("Sets", value: "\(prescription.sets + setsDelta)")
                    }
                    weightStepper
                } footer: {
                    Text(verbatim: "Week \(week) only. The plan stays as it is.")
                }
            }
            .navigationTitle("This week only")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        onSave(changes)
                        dismiss()
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    .accessibilityLabel(Text("Save"))
                    .disabled(changes.isEmpty)
                }
            }
            .cue(.selection, trigger: setsDelta)
            .cue(.selection, trigger: loadLb)
        }
        .presentationDetents([.medium])
        .interactiveDismissDisabled(!changes.isEmpty)
    }

    @ViewBuilder private var weightStepper: some View {
        if let planned = Self.startLb(prescription) {
            let load = loadLb ?? planned
            Stepper {
                LabeledContent(isAdded ? "Added weight" : "Weight", value: loadLabel(load))
            } onIncrement: {
                loadLb = steps(from: planned).next(load, .up)
            } onDecrement: {
                loadLb = steps(from: planned).next(load, .down)
            }
        }
    }

    /// A lift with the body's weight in it moves what is added.
    private var isAdded: Bool {
        if case .bodyweight = prescription.target { return true }
        return false
    }

    private var changes: [AdjustOp] { Self.changes(prescription, setsDelta: setsDelta, loadLb: loadLb) }

    private func steps(from planned: Double) -> Steps {
        let type = Catalog.exercise(prescription.exerciseID)?.loadingType ?? .machine
        let profile = Profile(context: context)
        let steps = profile.current()?.preferences?.steps ?? WeightUnit.current.standardSteps
        return Steps(
            planned: planned, step: Loads.step(for: type, steps: steps), loadingType: type, gym: profile.gym)
    }

    /// The weight this week opens with; nil when the lifter picks it by effort or it is help taken off.
    static func startLb(_ prescription: Prescription) -> Double? {
        if case .assisted = prescription.target { return nil }
        return prescription.target.loadLb.flatMap { $0 > 0 ? $0 : nil }
    }

    /// The weights a lift can take for one week: a usual step apart, each one
    /// the gym can load, from half the planned weight to a tenth over it.
    struct Steps {
        let planned: Double
        let step: Double
        let loadingType: LoadingType
        let gym: GymInput

        /// The next weight up or down; the same one at either end.
        func next(_ load: Double, _ way: Loads.SnapMode) -> Double {
            let target = load + (way == .up ? step : -step)
            var next = Loads.snap(target, loadingType: loadingType, gym: gym)
            // The gym's own step can be bigger than the usual one.
            if next == load { next = Loads.snap(target, loadingType: loadingType, gym: gym, mode: way) }
            if way == .down { return next >= planned / 2 ? next : load }
            // A light lift can still go up once.
            return next <= max(planned * 1.1, planned + step) || load == planned ? next : load
        }
    }

    static func changes(_ prescription: Prescription, setsDelta: Int, loadLb: Double?) -> [AdjustOp] {
        var changes: [AdjustOp] = []
        if setsDelta != 0 { changes.append(.changeSets(slotKey: prescription.slotKey, delta: setsDelta)) }
        if let loadLb, loadLb != startLb(prescription) {
            changes.append(.setLoad(slotKey: prescription.slotKey, loadLb: loadLb))
        }
        return changes
    }
}
