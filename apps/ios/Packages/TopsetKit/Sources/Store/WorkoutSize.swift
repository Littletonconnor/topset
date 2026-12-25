/// How much of a workout to start: all of it, what fits the time there is, or two sets of each lift.
public struct WorkoutSize: Equatable, Sendable {
    public enum Sets: Sendable {
        /// What Topset planned for the day, which after time away is two of each lift.
        case planned
        /// Two of each lift at most.
        case two
        /// Every set, asked for on a day Topset made easier.
        case all
    }

    /// The time there is today; the workout is cut to it, as `ShortWorkout` shows. Nil for as long as it takes.
    public var minutes: Int?
    public var sets: Sets

    public init(minutes: Int? = nil, sets: Sets = .planned) {
        self.minutes = minutes
        self.sets = sets
    }
}
