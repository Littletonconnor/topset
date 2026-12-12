import DesignSystem
import SwiftUI
import Training

/// Profile › Goal: what they train for, one of three. Picking one goes back.
struct GoalScreen: View {
    @Binding var goal: Goal

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section {
                ForEach(Goal.allCases, id: \.self) { choice in
                    ChoiceRow(choice.title, detail: choice.detail, isSelected: goal == choice) {
                        goal = choice
                        dismiss()
                    }
                }
            } footer: {
                Text("Sets your starting rep ranges. Your AI reads it with your own words.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Goal")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: goal)
    }
}
