/// How a lift's weight is logged. A barbell, dumbbell, machine or cable lift
/// logs the weight. A bodyweight lift (push-ups, pull-ups, dips) logs reps
/// alone, or the weight the lifter adds with a belt or vest.
public enum LoadMode: String, Codable, Sendable {
    /// The weight lifted, needed to log the set.
    case weight
    /// Weight added to bodyweight, "+25"; left blank, the set is bodyweight.
    case added
    /// Reps (or time and distance, on a hold or cardio) alone: no weight column.
    case repsOnly = "reps_only"

    /// The mode a lift is logged in.
    /// - Parameters:
    ///   - chosen: Add weight (`.added`) or Bodyweight only (`.repsOnly`) from
    ///     the lift's menu this workout; nil decides from the lift and its sets.
    ///   - loaded: a set of the lift carries weight, as one prefilled from a
    ///     session that added weight.
    ///   - isNew: the lifter has never done the lift.
    public static func of(_ lift: ExerciseTraits, chosen: LoadMode?, loaded: Bool, isNew: Bool) -> LoadMode {
        guard canSwitch(lift) else {
            return lift.tracking == .time || lift.tracking == .distanceTime ? .repsOnly : .weight
        }
        if let chosen, chosen != .weight { return chosen }
        // A weighted pull-up starts weighted; done without weight it stays so.
        let startsWeighted = lift.tracking == .weightReps && isNew
        return loaded || startsWeighted ? .added : .repsOnly
    }

    /// True for lifts the menu can switch: bodyweight lifts counted in reps.
    public static func canSwitch(_ lift: ExerciseTraits) -> Bool {
        lift.tracking == .reps || (lift.tracking == .weightReps && lift.loadingType == .bodyweight)
    }
}
