import DesignSystem
import Store
import SwiftUI
import Training

/// The weight and reps for one set, on steppers. Changes apply when the sheet
/// closes, as one write.
struct SetEditorSheet: View {
    let set: WorkoutSet
    let label: String
    /// The gym the plate hint and steps use.
    let gym: GymInput
    let steps: LoadSteps
    let onDone: (Double?, Int?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var load: Double
    @State private var reps: Double
    private let loading: LoadingType
    private let loadsWeight: Bool

    init(
        set: WorkoutSet,
        label: String,
        gym: GymInput = .standard,
        steps: LoadSteps = .standard,
        onDone: @escaping (Double?, Int?) -> Void
    ) {
        self.set = set
        self.label = label
        self.gym = gym
        self.steps = steps
        self.onDone = onDone
        let exercise = set.exercise.flatMap { Catalog.exercise($0.exerciseID) }
        loading = exercise?.loadingType ?? .barbell
        loadsWeight = exercise.map { $0.tracking != .reps } ?? true
        _load = State(initialValue: set.loadLb ?? Self.startingLoad(for: loading))
        _reps = State(initialValue: Double(set.reps ?? 8))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: Space.s6) {
                if loadsWeight {
                    ValueStepper(
                        label: loading == .bodyweight ? "Added weight" : "Weight",
                        value: $load,
                        step: Loads.step(for: loading, steps: steps),
                        range: 0...2000,
                        unit: "lb",
                        hint: loading == .barbell ? PlateMath.hint(loadLb: load, gym: gym) : nil,
                        format: poundsText
                    )
                }
                ValueStepper(label: "Reps", value: $reps, step: 1, range: 0...100, unit: nil, hint: nil) {
                    String(Int($0))
                }
                Spacer(minLength: 0)
            }
            .padding(Space.s4)
            .navigationTitle(label == "W" ? "Warm-up" : "Set \(label)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
        .presentationBackground(Palette.surface2)
        .onDisappear {
            onDone(loadsWeight ? load : set.loadLb, Int(reps))
        }
    }

    /// Where the weight starts when a set has none yet: the empty bar, a light
    /// dumbbell, or the top of a stack.
    private static func startingLoad(for loading: LoadingType) -> Double {
        switch loading {
        case .barbell: 45
        case .dumbbell: 20
        case .machine, .cable: 50
        case .bodyweight, .time: 0
        }
    }
}
