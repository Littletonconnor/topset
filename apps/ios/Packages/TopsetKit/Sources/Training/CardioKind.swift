/// The kind of cardio a catalog exercise is, for writing its pieces to Apple
/// Health as a workout of the matching type. Read from the exercise's id, so
/// a lifter's own cardio exercise counts as `other`.
public enum CardioKind: String, Sendable, CaseIterable {
    case running
    case walking
    case hiking
    case cycling
    case rowing
    case elliptical
    case swimming
    case skiing
    case stairs
    case jumpRope
    case intervals
    case dance
    case boxing
    case other

    /// Nil for anything that isn't cardio: distance with time, or a class or machine kept in time.
    public init?(exerciseID: String, tracking: Tracking) {
        guard tracking == .distanceTime || (tracking == .time && CardioExercises.isCardio(exerciseID)) else {
            return nil
        }
        let words = Set(exerciseID.split(separator: "-").map(String.init))
        let match: [(Set<String>, CardioKind)] = [
            (["run", "sprint"], .running),
            (["walk"], .walking),
            (["hike", "ruck"], .hiking),
            (["bike", "cycling"], .cycling),
            (["rowing", "rower"], .rowing),
            (["elliptical", "arc"], .elliptical),
            (["swimming", "swim"], .swimming),
            (["ski", "skiing"], .skiing),
            (["stair", "stepper"], .stairs),
            (["rope"], .jumpRope),
            (["hiit"], .intervals),
            (["dance", "aerobics"], .dance),
            (["bag", "shadowboxing"], .boxing),
        ]
        self = match.first { !$0.0.isDisjoint(with: words) }?.1 ?? .other
    }
}
