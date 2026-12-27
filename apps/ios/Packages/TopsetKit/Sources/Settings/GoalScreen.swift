import DesignSystem
import SwiftUI
import Training

/// Profile › Goal: what they train for, one of three. Picking one goes back.
struct GoalScreen: View {
    @Binding var goal: Goal?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section {
                ForEach(Goal.allCases, id: \.self) { choice in
                    SceneChoice(
                        choice.title, detail: choice.detail, exerciseID: choice.liftID, isSelected: goal == choice
                    ) {
                        goal = choice
                        dismiss()
                    }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: Space.s3, trailing: 0))
            } footer: {
                Text("Sets your starting rep ranges. Your AI reads it with your own words.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle("Goal")
        .navigationBarTitleDisplayMode(.inline)
        .cue(.selection, trigger: goal)
    }
}
