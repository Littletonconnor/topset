import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// Sets…, from a lift's ⋯ menu: how today's sets are done and what comes
/// with them. Style first (straight, top set and back-offs, rest-pause,
/// myo-reps, drop set) with the picked style's settings under it; then the
/// lift's warm-up, added weight on a bodyweight lift, superset, and its sets,
/// reps and weight in the program. A new style asks whether it is for today
/// or from now on.
struct SetsSheet: View {
    struct Actions {
        let warmUp: () -> Void
        /// Add weight (true) or Bodyweight only (false), on a bodyweight lift.
        let addsWeight: (Bool) -> Void
        let superset: () -> Void
        /// Opens the lift's sets, reps and weight in the program.
        let editInProgram: () -> Void
        let done: (Choice, HowLong) -> Void
    }

    let exercise: WorkoutExercise
    let gym: GymInput
    /// Whether a style can be set: a lift counted in reps, on its own.
    let takesStyle: Bool
    /// Whether the lift takes a weight, so warm-ups make sense.
    let warmsUp: Bool
    /// How a bodyweight lift logs its weight; nil on a lift that always logs one.
    let loadMode: LoadMode?
    /// Another lift on its own and not started yet, to pair it with.
    let canSuperset: Bool
    /// The lift fills a slot of the running program.
    let inProgram: Bool
    let actions: Actions

    @Environment(\.dismiss) private var dismiss
    @State private var choice: Choice
    @State private var asksHowLong = false

    init(
        exercise: WorkoutExercise, gym: GymInput, takesStyle: Bool, warmsUp: Bool, loadMode: LoadMode?,
        canSuperset: Bool,
        inProgram: Bool, actions: Actions
    ) {
        self.exercise = exercise
        self.gym = gym
        self.takesStyle = takesStyle && !exercise.isSetBySet
        self.warmsUp = warmsUp
        self.loadMode = loadMode
        self.canSuperset = canSuperset
        self.inProgram = inProgram
        self.actions = actions
        _choice = State(initialValue: Choice(exercise))
    }

    var body: some View {
        NavigationStack {
            Form {
                SceneSection(SceneCard(exercise.exerciseID, title: Text(verbatim: exercise.name), size: .strip))
                styleSection
                settingsSection
                liftSection
            }
            .scrollContentBackground(.hidden)
            .background(Palette.bg)
            .navigationTitle("Sets")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        if inProgram, choice != Choice(exercise) { asksHowLong = true } else { finish(.once) }
                    }
                    .asksHowLong(isPresented: $asksHowLong, in: .workout) { finish($0) }
                }
            }
        }
        .presentationDetents([.large])
        .interactiveDismissDisabled(choice != Choice(exercise))
    }

    private func finish(_ howLong: HowLong) {
        actions.done(choice, howLong)
        dismiss()
    }

    @ViewBuilder
    private var styleSection: some View {
        Section {
            Picker("Style", selection: $choice.scheme) {
                ForEach(Prescription.Scheme.allCases, id: \.self) { scheme in
                    Text(verbatim: Self.name(of: scheme)).tag(scheme)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
            .disabled(!takesStyle)
        } header: {
            Text("Style")
        } footer: {
            takesStyle ? Text(verbatim: PlanText.styleHow(choice.scheme)) : Text(Self.noStyle(exercise))
        }
    }

    @ViewBuilder
    private var settingsSection: some View {
        if takesStyle {
            switch choice.scheme {
            case .straight:
                EmptyView()
            case .topBackoff:
                Section {
                    let weights = weights
                    sharePicker("Back-offs", $choice.backoffPct, [5, 10, 15, 20]) { weights.backOff($0) }
                }
            case .restPause:
                Section {
                    countPicker("Mini sets", $choice.miniSets, 1...5)
                    secondsPicker($choice.pauseSeconds, [10, 15, 20, 30])
                }
            case .myoReps:
                Section {
                    secondsPicker($choice.myoPauseSeconds, [3, 5, 10, 15])
                }
            case .drop:
                Section {
                    countPicker("Drops", $choice.drops, 1...3)
                    let (weights, drops) = (weights, choice.drops)
                    sharePicker(drops == 1 ? "Drop to" : "Drops to", $choice.dropPct, [10, 15, 20, 25, 30]) {
                        weights.drops($0, count: drops)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var liftSection: some View {
        Section {
            if warmsUp {
                Button("Warm-up", systemImage: "flame", action: actions.warmUp)
            }
            if let loadMode, loadMode != .weight {
                Toggle(
                    "Add weight",
                    isOn: Binding(get: { loadMode == .added }, set: { adds in actions.addsWeight(adds) }))
            }
            if exercise.superset != nil {
                Button("Edit superset", systemImage: "link", action: actions.superset)
            } else if canSuperset {
                Button("Superset with…", systemImage: "link", action: actions.superset)
            }
            if inProgram {
                Button("Edit in program", systemImage: "square.and.pencil", action: actions.editInProgram)
            }
        }
    }

    private func countPicker(_ title: LocalizedStringKey, _ value: Binding<Int>, _ range: ClosedRange<Int>)
        -> some View
    {
        Picker(title, selection: value) {
            ForEach(Array(range), id: \.self) { Text(verbatim: "\($0)").tag($0) }
        }
    }

    private func secondsPicker(_ value: Binding<Int>, _ options: [Int]) -> some View {
        Picker("Pause", selection: value) {
            ForEach(options, id: \.self) { Text(verbatim: "\($0) s").tag($0) }
        }
    }
}

extension SetsSheet {
    /// "Rest-pause": a style's name, as Sets… and the picker show it.
    static func name(of scheme: Prescription.Scheme) -> String { PlanText.styleName(scheme) }

    /// Why the style is fixed on this lift.
    static func noStyle(_ exercise: WorkoutExercise) -> LocalizedStringKey {
        if exercise.isSetBySet { return "Each set has its own weight, from your program." }
        return exercise.superset != nil
            ? "Take the lift out of its superset to set a style." : "Set styles are for lifts counted in reps."
    }
}
