import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI
import Training

/// A lift's max to type, with the weights it makes for the weeks it holds.
struct MaxSheet: View {
    let plan: ProgramSpec
    let exerciseID: String
    let week: Int
    let onSave: (Double) -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var maxLb: Double
    /// Worked out when the number changes, never in `body`.
    @State private var weeks: [ProgramSpec.PercentWeek] = []

    init(plan: ProgramSpec, exerciseID: String, week: Int, onSave: @escaping (Double) -> Void) {
        self.plan = plan
        self.exerciseID = exerciseID
        self.week = week
        self.onSave = onSave
        _maxLb = State(initialValue: plan.maxLb(of: exerciseID) ?? 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                if !weeks.isEmpty {
                    PercentWeeks(exerciseID, weeks: weeks)
                        .clipShape(.rect(cornerRadius: Radius.xl))
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
                Section {
                    NumberField(
                        "Your max", value: $maxLb, unit: WeightUnit.current.symbol,
                        scale: WeightUnit.current.fromPounds(1), in: 0...1500)
                } footer: {
                    Text(
                        "The most you could lift once on a normal day. A training max works here too."
                    )
                }
            }
            .onChange(of: maxLb, initial: true) {
                weeks =
                    maxLb > 0
                    ? plan.percentWeeks(of: exerciseID, in: week, maxLb: maxLb, gym: Profile(context: context).gym) : []
            }
            .navigationTitle(Text(verbatim: Catalog.name(exerciseID)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        onSave(maxLb)
                        dismiss()
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    .accessibilityLabel(Text("Save"))
                    .disabled(maxLb <= 0 || maxLb == plan.maxLb(of: exerciseID))
                }
            }
        }
        .presentationDetents([.large])
        .interactiveDismissDisabled(maxLb != plan.maxLb(of: exerciseID) ?? 0)
    }
}
