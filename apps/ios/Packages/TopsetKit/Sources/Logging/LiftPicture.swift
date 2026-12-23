import DesignSystem
import Store
import SwiftUI
import Training

/// The picture at the top of the lift you're on: the lifter beside the bar
/// with today's plates on it, the dumbbell, the kettlebell or the stack with
/// its pin in, or the lifter alone in a landscape. It stays in place from set
/// to set, so when the weight changes the plates slide on. It folds away
/// while the keypad is open and at the largest text sizes, where the numbers
/// need the room.
struct LiftPicture: View {
    /// The set to load for: the one you're on, else the last one.
    let set: WorkoutSet?
    let gym: GymInput
    /// A set just beat the lift's best: the heaviest plate gets a gold band.
    let isBest: Bool

    static let height: CGFloat = 148

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let set, let id = set.exercise?.exerciseID, !typeSize.isAccessibilitySize {
            LoadedLift(exerciseID: id, loadLb: set.loadLb, gym: gym, isBest: isBest)
                .equatable()
                .frame(maxWidth: .infinity)
                .frame(height: Self.height)
                .background(Palette.surface1)
                .clipShape(.rect(cornerRadius: Radius.xl))
                .motionTransition(.fade)
                .accessibilityHidden(true)
        }
    }
}

/// The picture itself, from plain values, so the plates are worked out again
/// only when the lift or its weight changes, never on the screen's other redraws.
private struct LoadedLift: View, Equatable {
    let exerciseID: String
    let loadLb: Double?
    let gym: GymInput
    let isBest: Bool

    var body: some View {
        let id = exerciseID
        switch LiftLoad(Catalog.exercise(id), loadLb: loadLb, gym: gym) {
        case .lifter:
            LiftScene(id, light: TrailLight(at: .now), across: 0.5)
        case .bar(let plates):
            let metric = WeightUnit.current == .kilograms
            beside(id) {
                WeightBar(plates: plates.map { WeightPlate($0, metric: metric) }, gold: isBest, leading: Space.s2)
            }
        case .dumbbell(let label):
            beside(id) { weight(GymWeight(.dumbbell, label: label)).padding(.vertical, Space.s2) }
        case .kettlebell(let label):
            beside(id) { weight(GymWeight(.kettlebell, label: label)).padding(.vertical, Space.s2) }
        case .stack(let label, let share): beside(id) { weight(GymWeight(.stack, label: label, share: share)) }
        }
    }

    private func weight(_ weight: GymWeight) -> some View { weight.padding(.trailing, Space.s4) }

    /// The lifter on the leading side, what they pick up on the other.
    private func beside(_ id: String, @ViewBuilder _ gear: () -> some View) -> some View {
        HStack(spacing: 0) {
            ExerciseIcon(id, size: 124)
                .padding(.leading, Space.s3)
            gear()
        }
    }
}
