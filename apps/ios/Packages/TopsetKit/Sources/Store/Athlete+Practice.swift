import Contracts
import Foundation

extension Athlete {
    /// The lifter in the guide's practice workouts. Its rows live in memory
    /// only and are gone when the guide closes.
    static let practiceID = "ath_00000000000000000000000000"

    /// True for the guide's practice lifter, whose workouts send no
    /// notification and leave the real workout's alone.
    public var isPracticing: Bool { id == Self.practiceID }
}
