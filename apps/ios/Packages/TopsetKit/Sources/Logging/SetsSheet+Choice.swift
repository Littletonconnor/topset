import Contracts
import Store

extension SetsSheet {
    /// The style and its settings as the sheet edits them.
    struct Choice: Hashable {
        var scheme: Prescription.Scheme
        var backoffPct = 10
        var miniSets = 2
        var drops = 2
        var pauseSeconds = 15
        var myoPauseSeconds = 5
        var dropPct = 20

        /// Today's style on the lift, with every other setting at its default.
        init(_ exercise: WorkoutExercise) {
            scheme = exercise.scheme
            backoffPct = exercise.backoffPct ?? 10
            dropPct = exercise.dropPct ?? 20
            switch scheme {
            case .restPause:
                miniSets = exercise.miniSets ?? 2
                pauseSeconds = exercise.pauseSeconds ?? 15
            case .myoReps: myoPauseSeconds = exercise.pauseSeconds ?? 5
            case .drop: drops = exercise.miniSets ?? 2
            case .straight, .topBackoff: break
            }
        }

        /// The minis or drops after each set; nil for myo-reps, which go until one comes in short.
        var minis: Int? {
            switch scheme {
            case .restPause: miniSets
            case .drop: drops
            case .straight, .topBackoff, .myoReps: nil
            }
        }

        /// The pause between a set's parts; nil when the style has none to set.
        var pause: Int? {
            switch scheme {
            case .restPause: pauseSeconds
            case .myoReps: myoPauseSeconds
            case .straight, .topBackoff, .drop: nil
            }
        }

        /// The style and the settings it uses, for today's lift.
        var settings: SchemeSettings {
            SchemeSettings(
                scheme, backoffPct: scheme == .topBackoff ? backoffPct : nil, miniSets: minis, pauseSeconds: pause,
                dropPct: scheme == .drop ? dropPct : nil)
        }

        /// The same edit as a program change.
        var patch: PrescriptionPatch {
            var patch = PrescriptionPatch()
            patch.scheme = scheme
            patch.backoffPct = .some(scheme == .topBackoff ? backoffPct : nil)
            patch.miniSets = .some(minis)
            patch.pauseSeconds = .some(pause)
            patch.dropPct = .some(scheme == .drop ? dropPct : nil)
            return patch
        }
    }
}
