import Foundation
import Store

/// What a rest length picked in the big timer holds for.
enum RestKeeps {
    case sets, rounds
    /// The short pause after a warm-up, or before a mini set.
    case thisRest

    @MainActor
    init(after set: WorkoutSet?, in log: WorkoutLog) {
        guard let set, log.keepsRest(after: set) else {
            self = .thisRest
            return
        }
        self = set.exercise?.superset == nil ? .sets : .rounds
    }

    var title: LocalizedStringResource {
        switch self {
        case .sets: "Rest between sets"
        case .rounds: "Rest between rounds"
        case .thisRest: "This rest"
        }
    }
}
