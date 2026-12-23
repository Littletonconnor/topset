import Contracts
import DesignSystem
import Store
import SwiftUI
import Training

/// What someone did, in the landscape: the best lift of the day, or a walk or a run.
struct FriendScene: View {
    let workout: FriendWorkoutRecord
    /// Where the lifter stands, further along where words need the sky.
    var across: CGFloat = 0.5
    var share: CGFloat = 0.92

    var body: some View {
        LiftScene(Self.exerciseID(workout), light: TrailLight(at: .now), across: across, share: share)
    }

    /// The lift with a new best, else the first; a workout with nothing shared in it is a squat.
    static func exerciseID(_ workout: FriendWorkoutRecord?) -> String {
        guard let workout else { return "back-squat" }
        return (workout.lifts.first(where: \.newBest) ?? workout.lifts.first)?.exerciseID
            ?? (workout.metres == nil ? "back-squat" : RunExercises.walk)
    }
}

/// The plates a friend had on, for a barbell lift whose weight they share.
struct FriendLiftBar: View {
    let lift: FriendLiftRecord

    static func plates(_ lift: FriendLiftRecord, unit: WeightUnit = .current) -> [Double]? {
        guard let top = lift.topSet,
            case .bar(let plates) = LiftLoad(
                Catalog.exercise(lift.exerciseID), loadLb: top.loadLb, gym: unit.standardGym, unit: unit)
        else { return nil }
        return plates
    }

    var body: some View {
        if let plates = Self.plates(lift) {
            WeightBar(
                plates: plates.map { WeightPlate($0, metric: WeightUnit.current == .kilograms) }, gold: lift.newBest,
                leading: 40
            )
            .frame(height: 148)
        }
    }
}
