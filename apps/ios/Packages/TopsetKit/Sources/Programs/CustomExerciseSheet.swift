import DesignSystem
import Foundation
import Store
import SwiftData
import SwiftUI

/// "New exercise" in the chooser: a name and four choices, so volume,
/// progression and the weight step treat it like any catalog exercise.
struct CustomExerciseSheet: View {
    let onCreate: (CatalogExercise) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var name: String
    @State private var movement = ExerciseMovement.squat
    @State private var muscle = ExerciseMovement.squat.muscle
    @State private var equipment = ExerciseEquipment.barbell
    @State private var oneSide = false
    @FocusState private var naming: Bool

    init(name: String, onCreate: @escaping (CatalogExercise) -> Void) {
        _name = State(initialValue: name)
        self.onCreate = onCreate
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name, prompt: Text("Belt squat"))
                        .focused($naming)
                        .submitLabel(.done)
                }
                Section {
                    Picker("Movement", selection: $movement) {
                        ForEach(ExerciseMovement.allCases) { Text(verbatim: $0.name).tag($0) }
                    }
                    Picker("Main muscle", selection: $muscle) {
                        ForEach(ExerciseMovement.muscles, id: \.self) { Text(verbatim: Self.label($0)).tag($0) }
                    }
                    Picker("Equipment", selection: $equipment) {
                        ForEach(ExerciseEquipment.allCases) { Text(verbatim: $0.name).tag($0) }
                    }
                    Toggle("One side at a time", isOn: $oneSide)
                } footer: {
                    Text("Sets count toward the main muscle's weekly volume. You can't change these later.")
                }
            }
            .navigationTitle("New exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", action: create).disabled(trimmed.isEmpty)
                }
            }
            .onChange(of: movement) { _, new in muscle = new.muscle }
            .onAppear { naming = name.isEmpty }
        }
        .presentationDetents([.large])
    }

    private var trimmed: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func create() {
        let draft = ExerciseBook.Draft(
            name: trimmed, movement: movement, muscle: muscle, equipment: equipment, unilateral: oneSide)
        let exercise = ExerciseBook(context: context).create(draft)
        ExerciseIcon.register(drawing: ExerciseMovement.drawing(forIcon: exercise.icon), for: exercise.id)
        onCreate(exercise)
        dismiss()
    }

    /// "upper_chest" → "Upper chest".
    private static func label(_ muscle: String) -> String {
        let words = muscle.replacingOccurrences(of: "_", with: " ")
        return words.prefix(1).uppercased() + words.dropFirst()
    }
}
