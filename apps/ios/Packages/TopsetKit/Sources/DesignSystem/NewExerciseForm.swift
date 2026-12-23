import SwiftUI

/// "New exercise": a name and five choices, for an exercise the catalog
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
        /// How a set is logged, in the schema's words: "weight_reps", "time".
        public var tracking: String

        public init(movement: String, muscle: String, equipment: String, oneSide: Bool, tracking: String) {
            self.movement = movement
            self.muscle = muscle
            self.equipment = equipment
            self.oneSide = oneSide
            self.tracking = tracking
        }
    }

    private let movements: [Choice]
    private let muscles: [Choice]
    private let equipment: [Choice]
    private let trackings: [Choice]
    private let usualMuscle: @MainActor (String) -> String?
    private let usualTracking: @MainActor (_ equipment: String, _ current: String) -> String
    private let guess: @MainActor (String) -> Values?
    private let drawing: @MainActor (Values) -> String
    private let onAdd: @MainActor (String, Values) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var values: Values
    @State private var chosen = false
    @FocusState private var naming: Bool

    /// - Parameters:
    ///   - trackings: the ways a set can be logged: weight and reps, a hold, a carry, cardio.
    ///   - usualMuscle: the main muscle a movement implies, picked when the lifter changes the movement.
    ///   - usualTracking: the way of logging after the lifter changes the equipment.
    ///   - guess: the choices that fit a name, or nil to keep the current ones.
    ///   - drawing: the lifter doing the movement picked.
    public init(
        name: String, movements: [Choice], muscles: [Choice], equipment: [Choice], trackings: [Choice],
        defaults: Values, usualMuscle: @escaping @MainActor (String) -> String?,
        usualTracking: @escaping @MainActor (_ equipment: String, _ current: String) -> String,
        guess: @escaping @MainActor (String) -> Values?, drawing: @escaping @MainActor (Values) -> String,
        onAdd: @escaping @MainActor (String, Values) -> Void
    ) {
        self.movements = movements
        self.muscles = muscles
        self.equipment = equipment
        self.trackings = trackings
        self.usualMuscle = usualMuscle
        self.usualTracking = usualTracking
        self.guess = guess
        self.drawing = drawing
        self.onAdd = onAdd
        _name = State(initialValue: name)
        _values = State(initialValue: guess(name) ?? defaults)
    }

    public var body: some View {
        NavigationStack {
            Form {
                SceneSection(
                    SceneCard(
                        drawing(values),
                        title: Text(verbatim: name.isEmpty ? String(localized: "Your own lift") : name),
                        detail: Text(verbatim: movements.first { $0.id == values.movement }?.title ?? ""),
                        size: .strip))
                Section {
                    TextField("Name", text: $name, prompt: Text("Belt squat"))
                        .focused($naming)
                        .submitLabel(.done)
                }
                choices
            }
            .navigationTitle("New exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm, action: add).accessibilityLabel("Add").disabled(trimmed.isEmpty)
                }
            }
            .onChange(of: name) { _, typed in
                if !chosen, let guessed = guess(typed) { values = guessed }
            }
            .onAppear { naming = name.isEmpty }
        }
        .presentationDetents([.large])
    }

    /// The five choices, filled in from the name until the lifter changes one.
    private var choices: some View {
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
            Picker("Logged as", selection: choice(\.tracking)) {
                ForEach(trackings) { Text(verbatim: $0.title).tag($0.id) }
            }
            Toggle("One side at a time", isOn: choice(\.oneSide))
        } footer: {
            if chosen {
                Text("Each set counts toward the main muscle's sets per week. You can't change these later.")
            } else {
                Text("Filled in from similar exercises. Each set counts toward the main muscle's sets per week.")
            }
        }
    }

    private var trimmed: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// A picker's binding: a change is the lifter's own choice, so guessing
    /// stops, a new movement brings its usual muscle, and new equipment its
    /// usual way of logging.
    private func choice<Value>(_ field: WritableKeyPath<Values, Value>) -> Binding<Value> {
        Binding(
            get: { values[keyPath: field] },
            set: { new in
                values[keyPath: field] = new
                chosen = true
                let movement: AnyKeyPath = \Values.movement
                if field == movement, let muscle = usualMuscle(values.movement) { values.muscle = muscle }
                let equipment: AnyKeyPath = \Values.equipment
                if field == equipment { values.tracking = usualTracking(values.equipment, values.tracking) }
            }
        )
    }

    private func add() {
        onAdd(trimmed, values)
        dismiss()
    }
}
