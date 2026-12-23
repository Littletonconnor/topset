import Contracts
import DesignSystem
import Store
import SwiftUI

/// A lift in a ready-made program: how hard to push it, why it is there, and
/// up to three lifts that do the same job, best first.
struct ReadyLiftSheet: View {
    let prescription: Prescription
    let swaps: [CatalogExercise]
    let onSwap: (CatalogExercise) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: Space.s3) {
                        ExerciseIcon(prescription.exerciseID, size: 64)
                        AnswerText(title: PlanText.setsAndReps(prescription), detail: Self.effort(prescription))
                    }
                    .listRowBackground(Palette.surface1)
                }
                if let why = ReadyProgram.why(prescription.exerciseID) {
                    Section(label: "Why it’s here") {
                        Text(verbatim: why).listRowBackground(Palette.surface1)
                    }
                }
                if !swaps.isEmpty { swapSection }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle(Text(verbatim: Catalog.name(prescription.exerciseID)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var swapSection: some View {
        Section(label: "Swap it for") {
            ForEach(swaps) { exercise in
                Button {
                    onSwap(exercise)
                    dismiss()
                } label: {
                    HStack(spacing: Space.s3) {
                        ExerciseIcon(exercise.id, size: 44)
                        AnswerText(title: exercise.name, detail: ReadyProgram.why(exercise.id) ?? "")
                        Spacer(minLength: 0)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .listRowBackground(Palette.surface1)
            }
        }
    }

    /// "Stop with 3 reps left in week 1, then push a little closer each week."
    static func effort(_ prescription: Prescription) -> String {
        let left = max(0, 10 - Int(prescription.rpe?.max ?? 8))
        return String(localized: "Stop with \(left) reps left in week 1, then push a little closer each week.")
    }
}
