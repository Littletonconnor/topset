import Contracts
import DesignSystem
import SwiftUI

/// Behind the builder's first page: how long the program runs, its lighter
/// weeks, and how weights go up. All of it is filled in before it opens.
struct LengthAndWeightsScreen: View {
    @Bindable var draft: PlanDraft

    var body: some View {
        Form {
            Section {
                NumberField("Length", count: $draft.plan.weeks, unit: "weeks", in: 1...26)
                DeloadPicker(plan: $draft.plan)
            } header: {
                SectionLabel("Length and deload")
            }
            Section {
                ProgressionPicker(progression: $draft.plan.progression)
                RampToggle(plan: $draft.plan)
            } header: {
                InfoHeader("How weights go up", topic: .progression)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Length and weights")
        .navigationBarTitleDisplayMode(.inline)
    }
}
