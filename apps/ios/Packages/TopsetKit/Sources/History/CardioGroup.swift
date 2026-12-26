import Foundation
import Store
import Training

/// What one cardio page is about: every run, every walk, every ride, or one
/// machine, class or swim of its own.
nonisolated enum CardioGroup: Hashable, Sendable {
    case runs, walks, rides
    /// A catalog slug such as "rowing-machine".
    case only(String)

    static func of(_ exerciseID: String) -> CardioGroup {
        switch CardioExercises.family(exerciseID) {
        case .run: .runs
        case .walk: .walks
        case .ride: .rides
        case .other, nil: .only(exerciseID)
        }
    }

    /// "Runs", or "Rowing Machine".
    var title: String {
        if case .only(let exerciseID) = self { return RunningWords().title(exerciseID) }
        return noun.title
    }

    var noun: SessionNoun {
        switch self {
        case .runs: .run
        case .walks: .walk
        case .rides: .ride
        case .only(let exerciseID): .of(exerciseID)
        }
    }

    /// Who stands on the ground before there is one to say.
    var exerciseID: String {
        switch self {
        case .runs: RunExercises.outdoor
        case .walks: RunExercises.walk
        case .rides: "stationary-bike"
        case .only(let exerciseID): exerciseID
        }
    }
}
