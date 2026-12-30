import Foundation
import Store

/// Where the lifter is on the live workout: the lift on screen and a hold
/// being timed. Kept on this phone as it changes, so a workout minimized, or
/// one iOS ended in the background, opens again where it was left.
struct WorkoutPlace: Codable, Equatable {
    static let key = "liveWorkout.place"

    let workoutID: String
    /// The lift on screen; nil once every lift is done.
    let liftID: String?
    /// The set logged last as it was kept. One logged since, on the Watch or
    /// the Lock Screen, says more about where the lifter is than the page did.
    let lastLoggedID: String?
    let hold: HoldTimer?

    func keep(in defaults: UserDefaults = .standard) {
        guard let data = Diagnostics.attempt({ try JSONEncoder().encode(self) }) else { return }
        defaults.set(data, forKey: Self.key)
    }

    /// The place kept for this workout; nil for any other.
    static func kept(for workoutID: String, in defaults: UserDefaults = .standard) -> WorkoutPlace? {
        guard let data = defaults.data(forKey: key),
            let place = Diagnostics.attempt({ try JSONDecoder().decode(WorkoutPlace.self, from: data) }),
            place.workoutID == workoutID
        else { return nil }
        return place
    }

    static func forget(in defaults: UserDefaults = .standard) { defaults.removeObject(forKey: key) }

    /// The hold still being timed, while its set waits to be logged. One left
    /// running past `HoldTimer.longest` was forgotten, not held.
    func hold(in progress: WorkoutProgress, at now: Date) -> HoldTimer? {
        guard let hold, hold.held(at: now) <= HoldTimer.longest,
            progress.entries.contains(where: { $0.sets.contains { $0.id == hold.setID && !$0.isLogged } })
        else { return nil }
        return hold
    }

    /// The lift to open on: the one that was on screen while it still has sets
    /// to do and nothing was logged since, else the one with the next set.
    func opening(in progress: WorkoutProgress) -> String? {
        guard let liftID, progress.lastLogged?.id == lastLoggedID, progress.block(of: liftID) != nil,
            !progress.isBlockDone(liftID), progress.entry(liftID)?.exercise.isCircuit == false
        else { return progress.opening }
        return liftID
    }
}
