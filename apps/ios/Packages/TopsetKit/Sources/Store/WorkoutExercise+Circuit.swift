import Contracts

/// A HIIT workout's moves: lifts done in turn as a superset is, with a rest between them too.
extension WorkoutExercise {
    /// Whether this is a HIIT workout's move.
    public var isCircuit: Bool { circuitRestSeconds != nil }

    /// Its rests as the account keeps them; nil on every other lift.
    var circuit: CircuitRecord? {
        get {
            circuitRestSeconds.map {
                CircuitRecord(
                    moveRestS: min(max($0, 0), Self.longestRest),
                    roundRestS: min(max(supersetRestSeconds ?? HIITPlan.usualRoundRest, 0), Self.longestRest))
            }
        }
        set {
            circuitRestSeconds = newValue?.moveRestS
            supersetRestSeconds = newValue?.roundRestS
        }
    }

    private static let longestRest = 3600
}

extension Workout {
    /// Whether any of it is done in timed rounds.
    public var isHIIT: Bool { exercises.contains(where: \.isCircuit) }
}
