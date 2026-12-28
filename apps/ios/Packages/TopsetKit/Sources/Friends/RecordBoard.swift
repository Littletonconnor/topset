import Contracts
import Foundation
import Store
import Training

/// One record: everyone who has a figure for it, the best first.
struct RecordBoard: Identifiable, Equatable {
    struct Row: Identifiable, Equatable {
        let place: Int
        let person: Leaders.Person
        let entry: FriendLeaderboardRecord.Entry
        var id: String { person.id }
    }

    let id: String
    let kind: FriendLeaderboardRecord.RecordKind
    /// The lift whose est. max it ranks.
    let exerciseID: String?
    let rows: [Row]
    /// Friends who keep the figure private.
    let hidden: [Leaders.Person]

    /// Nil when nobody on the leaderboard has it.
    init?(_ record: FriendLeaderboardRecord.Record, people: [String: Leaders.Person]) {
        id = record.id
        kind = record.kind
        exerciseID = record.exerciseID
        let best = record.entries.compactMap { entry in people[entry.athleteID].map { (person: $0, entry: entry) } }
        rows = best.enumerated().map { index, row in
            // The best come first, so the first one level with it has its place.
            let place = 1 + (best.firstIndex { $0.entry.value == row.entry.value } ?? index)
            return Row(place: place, person: row.person, entry: row.entry)
        }
        hidden = record.private.compactMap { people[$0] }
        if rows.isEmpty { return nil }
    }

    /// Whoever holds it.
    var holder: Row { rows[0] }
    var mine: Row? { rows.first(where: \.person.me) }
    /// The lifter alone holds it.
    var isMine: Bool { mine?.place == 1 && (rows.count == 1 || rows[1].place > 1) }
    var isCardio: Bool { kind == .fastestMile || kind == .longestOuting }

    /// The nearest friend above the lifter, or the next one under them, or with neither whoever holds it.
    var rival: Row? {
        guard let mine else { return holder }
        return rows.last { !$0.person.me && $0.place < mine.place } ?? rows.first { !$0.person.me }
    }

    /// The lifter's records, or with none those of whoever holds the most.
    static func mostHeld(_ boards: [RecordBoard]) -> [RecordBoard] {
        let mine = boards.filter(\.isMine)
        if !mine.isEmpty { return mine }
        let held = Dictionary(grouping: boards) { $0.holder.person.id }
        return boards.compactMap { held[$0.holder.person.id] }.max { $0.count < $1.count } ?? []
    }

    /// The exercise drawn for it.
    var picture: String {
        switch kind {
        case .lift: exerciseID ?? "back-squat"
        case .pullUps: "pull-up"
        case .mostAdded: holder.entry.exerciseID ?? "back-squat"
        case .fastestMile: "run"
        case .longestOuting: "walk"
        }
    }
}
