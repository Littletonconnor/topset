import Contracts
import Foundation
import Store

/// Cheers on the reader's own newest workout from the last two days: the
/// line on Home's Friends row ("Alex and Sam cheered Push day"), their faces,
/// and for each friend who cheered, their newest workout to cheer back.
struct CheersText: Equatable {
    struct Back: Identifiable, Equatable {
        let id: String
        /// "Alex".
        let name: String
        let fullName: String
        /// Their newest workout on the tab, to cheer; nil when none is there.
        let workout: FriendWorkoutRecord?
    }

    /// Cheers count as news this many days after the workout.
    static let freshDays = 2

    let line: String
    /// The workout they cheered.
    let mine: FriendWorkoutRecord
    let faces: [CheererRecord]
    let backs: [Back]

    /// Nil with no cheers on a recent workout of the reader's.
    init?(_ tab: FriendsTabRecord, today: String, calendar: Calendar = .current) {
        guard let meID = tab.people.first(where: \.me)?.athleteID,
            let day = LocalDate.date(from: today, calendar: calendar),
            let cutoff = calendar.date(byAdding: .day, value: -Self.freshDays, to: day)
        else { return nil }
        let since = LocalDate.string(for: cutoff, calendar: calendar)
        guard
            let mine = (tab.mine ?? tab.latest).first(where: { $0.athleteID == meID && $0.localDate >= since }),
            let cheered = FriendsText.cheered(mine.cheeredBy.filter { $0.athleteID != meID }, meID: meID)
        else { return nil }
        let cheerers = mine.cheeredBy.filter { $0.athleteID != meID }
        line = "\(cheered) \(mine.name)"
        self.mine = mine
        faces = cheerers
        backs = cheerers.map { cheerer in
            Back(
                id: cheerer.athleteID, name: FriendsText.firstName(cheerer.displayName),
                fullName: cheerer.displayName,
                workout: tab.latest.first { $0.athleteID == cheerer.athleteID })
        }
    }
}
