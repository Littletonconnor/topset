import Foundation
import Store
import Training

/// A finished workout's sets as they stood on Edit sets when the app was left,
/// so iOS ending the app never loses a correction half made. They wait for a
/// day, for that workout only, and only while nothing else has changed it.
public struct KeptEdits: Codable, Equatable {
    static let key = "editSets.kept"
    static let longest: TimeInterval = 86_400

    struct Row: Codable, Equatable {
        let id: String
        let input: SetInput
    }

    let workoutID: String
    /// The workout's version the edits were made to.
    let rev: Int
    let keptAt: Date
    /// Each lift's sets, by the lift's id.
    let lifts: [String: [Row]]

    init(_ edits: [LiftEdit], of workout: Workout, at now: Date = .now) {
        workoutID = workout.id
        rev = workout.rev
        keptAt = now
        lifts = Dictionary(
            edits.map { ($0.id, $0.sets.map { Row(id: $0.id, input: $0.input) }) },
            uniquingKeysWith: { first, _ in first })
    }

    func keep(in defaults: UserDefaults = .standard) {
        guard let data = Diagnostics.attempt({ try JSONEncoder().encode(self) }) else { return }
        defaults.set(data, forKey: Self.key)
    }

    public static func forget(in defaults: UserDefaults = .standard) { defaults.removeObject(forKey: key) }

    /// The workout's lifts to edit, with what was kept for it put back.
    static func opening(
        _ workout: Workout, at now: Date = .now, in defaults: UserDefaults = .standard
    ) -> [LiftEdit] {
        let edits = WorkoutLog.edits(of: workout)
        guard let data = defaults.data(forKey: key),
            let kept = Diagnostics.attempt({ try JSONDecoder().decode(KeptEdits.self, from: data) }),
            kept.workoutID == workout.id, kept.rev == workout.rev, now.timeIntervalSince(kept.keptAt) < longest
        else { return edits }
        return edits.map { kept.putBack(on: $0) }
    }

    private func putBack(on lift: LiftEdit) -> LiftEdit {
        guard let rows = lifts[lift.id] else { return lift }
        var edited = lift
        edited.sets = rows.compactMap { row -> WorkoutSet? in
            var set = lift.sets.first { $0.id == row.id }
            if set == nil {
                // One the lifter added on Edit sets.
                var added = lift
                added.addSet()
                set = added.sets.last
            }
            set?.take(row.input)
            return set
        }
        return edited
    }
}

extension WorkoutSet {
    fileprivate func take(_ input: SetInput) {
        type = input.type
        loadLb = input.loadLb
        reps = input.reps
        durationS = input.durationS
        distanceM = input.distanceM
        rpe = input.rpe
    }
}
