import Contracts
import Foundation
import Store
import SwiftData
import Training

/// Cheers since the lifter last lifted, waiting for their next workout: the
/// banner before its first set. Walks and runs show none on the way and use
/// none up.
struct CheerWaiting: Equatable {
    /// Who cheered, first to last.
    let faces: [CheererRecord]
    /// "Sam and Jo cheered".
    let title: String
    /// "Your last workout, Push", or "Your last walk".
    let detail: String

    /// Nil with no cheers on it, or when the server hasn't sent it back yet.
    ///
    /// - Parameter since: the ids of what the lifter finished since they last
    ///   lifted, that workout included. A cheer greets one workout.
    init?(_ tab: FriendsTabRecord, since: [String]) {
        let me = tab.people.first(where: \.me)?.athleteID
        let recent = (tab.mine ?? []).filter { since.contains($0.sessionID) }
        guard let workout = recent.first(where: { $0.cheeredBy.contains { $0.athleteID != me } }) else { return nil }
        let faces = workout.cheeredBy.filter { $0.athleteID != me }
        guard let title = FriendsText.cheered(faces, meID: me) else { return nil }
        self.faces = faces
        self.title = title
        if workout.metres == nil {
            detail = String(localized: "Your last workout, \(workout.name)")
        } else if workout.lifts.contains(where: { RunExercises.isWalk($0.exerciseID) }) {
            detail = String(localized: "Your last walk")
        } else {
            detail = String(localized: "Your last run")
        }
    }

    /// What the lifter finished, newest first, back to their last workout with a lift in it.
    @MainActor
    static func since(in context: ModelContext) -> [String] {
        var recent = WorkoutQuery.completed()
        recent.fetchLimit = 12
        let finished = Diagnostics.attempt { try context.fetch(recent) } ?? []
        let lifted = finished.firstIndex(where: OwnWeek.lifted) ?? finished.endIndex
        return finished.prefix(lifted + 1).map(\.id)
    }
}
