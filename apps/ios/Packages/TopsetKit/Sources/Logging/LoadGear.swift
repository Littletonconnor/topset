import DesignSystem
import Store
import SwiftUI
import Training

/// The weight to pick up, as it looks in the gym: the bar with its plates, the dumbbell, the kettlebell, the ball,
/// the stack with its pin in, or the plates that weigh as much. A lift done with no weight gets a plate for each
/// set done.
struct LoadGear: View {
    private let exercise: CatalogExercise?
    private let loadLb: Double?
    private let gym: GymInput
    private let isBest: Bool
    private let done: [String]

    /// - Parameter done: what each set done came to, for a lift with no weight.
    init(_ exercise: CatalogExercise?, loadLb: Double?, gym: GymInput, isBest: Bool = false, done: [String] = []) {
        self.exercise = exercise
        self.loadLb = loadLb
        self.gym = gym
        self.isBest = isBest
        self.done = done
    }

    var body: some View {
        let metric = WeightUnit.current == .kilograms
        switch LiftLoad.forSet(exercise, loadLb: loadLb, gym: gym) {
        case .lifter: LoadedPin(sets: done, gold: isBest)
        case .plates(let plates, let label):
            LoadedPin(plates: plates.map { WeightPlate($0, metric: metric) }, label: label, gold: isBest)
        case .bar(let plates):
            WeightBar(plates: plates.map { WeightPlate($0, metric: metric) }, gold: isBest, leading: 2)
                .padding(.vertical, Space.s2)
        case .dumbbell(let label): GymWeight(.dumbbell, label: label).padding(.vertical, Space.s3)
        case .kettlebell(let label): GymWeight(.kettlebell, label: label).padding(.vertical, Space.s2)
        case .ball(let label): GymWeight(.ball, label: label).padding(.vertical, Space.s4)
        case .stack(let label, let share): GymWeight(.stack, label: label, share: share)
        }
    }
}
