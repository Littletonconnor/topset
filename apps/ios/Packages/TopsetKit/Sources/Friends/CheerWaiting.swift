import Contracts
import Foundation
import Store
import Training

/// Cheers on the lifter's last workout, waiting for the next one: the banner
/// before the first set, or the flag on the trail of a walk or a run.
struct CheerWaiting: Equatable {
    /// Who cheered, first to last.
    let faces: [CheererRecord]
    /// "Sam and Jo cheered".
    let title: String
    /// "Your last workout, Push", or "Your last walk".
    let detail: String

    /// How far into a walk or a run the flag stands: the first mile, or the first kilometre.
    static var flagAt: Double { DistanceUnit.long.symbol(unit: .current).metres }

    /// Nil with no cheers on it, or when the server hasn't sent it back yet.
    ///
    /// - Parameter last: the id of the lifter's last finished workout. A cheer
    ///   greets one workout: once that is finished, it is the last one.
    init?(_ tab: FriendsTabRecord, last: String?) {
        let me = tab.people.first(where: \.me)?.athleteID
        guard let workout = tab.mine?.first(where: { $0.sessionID == last }) else { return nil }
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

    /// "Sam’s cheer is at 1 mi" on the way there, then who cheered.
    func line(after metres: Double) -> String {
        guard metres < Self.flagAt else { return title }
        let place = FriendsText.distance(Self.flagAt)
        let name = faces.first.map { FriendsText.firstName($0.displayName) } ?? ""
        switch faces.count {
        case 1: return String(localized: "\(name)’s cheer is at \(place)")
        case 2:
            return String(
                localized: "Cheers from \(name) and \(FriendsText.firstName(faces[1].displayName)) are at \(place)")
        default: return String(localized: "\(faces.count) cheers are at \(place)")
        }
    }
}
