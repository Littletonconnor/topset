import SwiftUI

/// "New exercise": a name and four choices, for an exercise the catalog
/// lacks. While the lifter types, the choices follow `guess`, so a name like
/// "Cable hip flexion" fills itself in; once they change a choice, the form
/// stops guessing. Features pass the choices in the schema's words and make
/// the exercise in `onAdd`.
public struct NewExerciseForm: View {
    public struct Choice: Identifiable, Hashable, Sendable {
        /// The schema's word, such as "upper_chest".
        public let id: String
        public let title: String

        public init(id: String, title: String) {
            self.id = id
            self.title = title
        }
    }

    public struct Values: Equatable, Sendable {
        public var movement: String
        public var muscle: String
        public var equipment: String
        public var oneSide: Bool

        public init(movement: String, muscle: String, equipment: String, oneSide: Bool) {
            self.movement = movement
            self.muscle = muscle
            self.equipment = equipment
            self.oneSide = oneSide
        }
    }

    private let movements: [Choice]
    private let muscles: [Choice]
    private let equipment: [Choice]
    private let usualMuscle: @MainActor (String) -> String?
    private let guess: @MainActor (String) -> Values?
    private let onAdd: @MainActor (String, Values) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var values: Values
    @State private var chosen = false
    @FocusState private var naming: Bool

    /// - Parameters:
    ///   - usualMuscle: the main muscle a movement implies, picked when the lifter changes the movement.
    ///   - guess: the choices that fit a name, or nil to keep the current ones.
    public init(
        name: String, movements: [Choice], muscles: [Choice], equipment: [Choice], defaults: Values,
        usualMuscle: @escaping @MainActor (String) -> String?, guess: @escaping @MainActor (String) -> Values?,
        onAdd: @escaping @MainActor (String, Values) -> Void
    ) {
        self.movements = movements
        self.muscles = muscles
        self.equipment = equipment
        self.usualMuscle = usualMuscle
        self.guess = guess
        self.onAdd = onAdd
        _name = State(initialValue: name)
        _values = State(initialValue: guess(name) ?? defaults)
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name, prompt: Text("Belt squat"))
                        .focused($naming)
                        .submitLabel(.done)
                }
                Section {
                    Picker("Movement", selection: choice(\.movement)) {
                        ForEach(movements) { Text(verbatim: $0.title).tag($0.id) }
                    }
                    Picker("Main muscle", selection: choice(\.muscle)) {
                        ForEach(muscles) { Text(verbatim: $0.title).tag($0.id) }
                    }
                    Picker("Equipment", selection: choice(\.equipment)) {
                        ForEach(equipment) { Text(verbatim: $0.title).tag($0.id) }
                    }
                    Toggle("One side at a time", isOn: choice(\.oneSide))
                } footer: {
                    if chosen {
                        Text("Sets count toward the main muscle's weekly volume. You can't change these later.")
                    } else {
                        Text("Filled in from similar exercises. Sets count toward the main muscle's weekly volume.")
                    }
                }
            }
            .navigationTitle("New exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", action: add).disabled(trimmed.isEmpty)
                }
            }
            .onChange(of: name) { _, typed in
                if !chosen, let guessed = guess(typed) { values = guessed }
            }
            .onAppear { naming = name.isEmpty }
        }
        .presentationDetents([.large])
    }

    private var trimmed: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// A picker's binding: a change is the lifter's own choice, so guessing
    /// stops, and a new movement brings its usual muscle.
    private func choice<Value>(_ field: WritableKeyPath<Values, Value>) -> Binding<Value> {
        Binding(
            get: { values[keyPath: field] },
            set: { new in
                values[keyPath: field] = new
                chosen = true
                let movement: AnyKeyPath = \Values.movement
                if field == movement, let muscle = usualMuscle(values.movement) { values.muscle = muscle }
            }
        )
    }

    private func add() {
        onAdd(trimmed, values)
        dismiss()
    }
}
