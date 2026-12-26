import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// Sets or moves one goal: a weight and reps typed straight in, the
/// pace the goal needs from where the program started against the lift's own
/// pace, and Topset's suggestion one tap away.
struct GoalSheet: View {
    let suggestion: GoalSuggestion
    let onSave: (GoalSet) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var loadLb: Double
    @State private var reps: Int

    init(suggestion: GoalSuggestion, onSave: @escaping (GoalSet) -> Void) {
        self.suggestion = suggestion
        self.onSave = onSave
        let start = suggestion.current ?? suggestion.suggested
        _loadLb = State(initialValue: start.loadLb)
        _reps = State(initialValue: start.reps)
    }

    var body: some View {
        NavigationStack {
            form
                .scrollContentBackground(.hidden)
                .background(Palette.bg)
                .navigationTitle("Goal")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(role: .confirm) { onSave(goal) }
                            .disabled(loadLb <= 0)
                    }
                }
        }
        .presentationDetents([.medium, .large])
        .interactiveDismissDisabled(goal != suggestion.current ?? suggestion.suggested)
    }

    private var form: some View {
        Form {
            SceneSection(
                SceneCard(
                    suggestion.exerciseID, title: Text(verbatim: suggestion.name),
                    detail: loadLb > 0
                        ? Text(verbatim: CheckInText.set(goal)).monospacedDigit() : Text("Pick a weight and reps"),
                    size: .strip))
            Section {
                NumberField(
                    "Weight", value: $loadLb, unit: WeightUnit.current.symbol,
                    scale: WeightUnit.current.fromPounds(1), in: 0...1500)
                NumberField("Reps", count: $reps, in: 1...BlockGoals.maxGoalReps)
            } footer: {
                if let pace = CheckInText.pace(needed: suggestion.neededPerWeek(goal), own: suggestion.lbPerWeek) {
                    Text(verbatim: pace)
                }
            }
            if let start = suggestion.start {
                Section {
                    Text(verbatim: GoalsScreen.atStart(start))
                    LabeledContent("Suggested", value: CheckInText.set(suggestion.suggested))
                    if goal != suggestion.suggested {
                        Button("Use suggested") {
                            loadLb = suggestion.suggested.loadLb
                            reps = suggestion.suggested.reps
                        }
                    }
                } footer: {
                    Text("Suggested from how fast this lift has been going up.")
                }
            }
        }
    }

    private var goal: GoalSet {
        GoalSet(loadLb: loadLb, reps: reps)
    }
}
