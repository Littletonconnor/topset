import Contracts
import Foundation
import Store

/// Cheers on the reader's own newest workout from the last two days: the
/// line on Home's Friends row ("Alex and Sam cheered Push day") and their faces.
/// Cheering back is on their own row, beside their week.
struct CheersText: Equatable {
    /// Cheers count as news this many days after the workout.
    static let freshDays = 2

    let line: String
    /// The workout they cheered.
    let mine: FriendWorkoutRecord
    let faces: [CheererRecord]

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
        line = "\(cheered) \(mine.name)"
        self.mine = mine
        faces = mine.cheeredBy.filter { $0.athleteID != meID }
    }
}
