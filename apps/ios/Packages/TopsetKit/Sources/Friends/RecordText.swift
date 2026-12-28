import Contracts
import Foundation
import Store
import Training

/// What each record is called and how its figures read.
enum RecordText {
    /// "Bench press", as it is said in a gym.
    static func name(_ board: RecordBoard) -> String {
        switch board.kind {
        case .lift:
            switch board.exerciseID {
            case "barbell-bench-press"?: String(localized: "Bench press")
            case "back-squat"?: String(localized: "Squat")
            case "deadlift"?: String(localized: "Deadlift")
            case "overhead-press"?: String(localized: "Overhead press")
            case let id?: Catalog.name(id)
            case nil: ""
            }
        case .pullUps: String(localized: "Pull-ups")
        case .mostAdded: String(localized: "Most added to a lift")
        case .fastestMile: String(localized: "Fastest mile")
        case .longestOuting: String(localized: "Longest walk or run")
        }
    }

    /// Inside a sentence: "the bench record", "the mile record".
    static func short(_ board: RecordBoard) -> String {
        switch board.kind {
        case .lift where board.exerciseID == "barbell-bench-press": String(localized: "bench")
        case .lift: name(board).lowercased()
        case .pullUps: String(localized: "pull-up")
        case .mostAdded: String(localized: "most added")
        case .fastestMile: String(localized: "mile")
        case .longestOuting: String(localized: "distance")
        }
    }

    /// Over a record's headline: "Bench press, est. max, last 3 months".
    static func measure(_ board: RecordBoard) -> String { String(localized: "\(title(board)), last 3 months") }

    /// On a tile: the record on one line, and what its figure is beside the figure.
    static func tile(_ board: RecordBoard) -> (name: String, note: String?) {
        switch board.kind {
        case .lift: (name(board), String(localized: "est. max"))
        case .pullUps: (name(board), String(localized: "in one set"))
        case .mostAdded: (String(localized: "Most added"), String(localized: "est. max"))
        case .fastestMile, .longestOuting: (name(board), nil)
        }
    }

    /// The record and what its figure is: "Bench press, est. max".
    static func title(_ board: RecordBoard) -> String {
        switch board.kind {
        case .lift: String(localized: "\(name(board)), est. max")
        case .pullUps: String(localized: "Pull-ups in one set")
        case .mostAdded: String(localized: "Most added, est. max")
        case .fastestMile, .longestOuting: name(board)
        }
    }

    /// "274 lb", "14 reps", "+45 lb", "6:42", "8.2 mi".
    static func figure(_ value: Double, _ kind: FriendLeaderboardRecord.RecordKind, unit: WeightUnit = .current)
        -> String
    {
        switch kind {
        case .lift: loadLabel(value, unit: unit, whole: true)
        case .mostAdded: "+\(loadLabel(value, unit: unit, whole: true))"
        case .pullUps: reps(Int(value.rounded()))
        case .fastestMile: FigureText.duration(Int(value.rounded()))
        case .longestOuting: FriendsText.distance(value, tenths: true, unit: unit)
        }
    }

    private static func reps(_ count: Int) -> String {
        count == 1 ? String(localized: "1 rep") : String(localized: "\(count) reps")
    }

    /// Under a name: "245 × 4", the lift they added to, or the day.
    static func detail(
        _ entry: FriendLeaderboardRecord.Entry, _ kind: FriendLeaderboardRecord.RecordKind,
        unit: WeightUnit = .current, now: Date = .now
    ) -> String? {
        if kind == .lift {
            return entry.set.map { "\(loadText($0.loadLb, unit: unit)) × \($0.reps)" }
        }
        if kind == .mostAdded { return entry.exerciseID.map { Catalog.name($0) } }
        return entry.localDate.map { FriendsText.when($0, starting: true, now: now) }
    }

    /// How far apart two are, from each figure as it is written: "7 lb", "49 sec"; nil when they read the same.
    static func apart(
        _ one: Double, _ other: Double, _ kind: FriendLeaderboardRecord.RecordKind, unit: WeightUnit = .current
    ) -> String? {
        switch kind {
        case .lift, .mostAdded:
            let written = { (pounds: Double) in Double(loadText(pounds, unit: unit, whole: true)) ?? pounds }
            let gap = abs(written(one) - written(other))
            return gap < 0.05 ? nil : "\(decimalText(gap)) \(unit.symbol)"
        case .pullUps:
            let gap = Int(abs(one - other).rounded())
            return gap == 0 ? nil : reps(gap)
        case .fastestMile:
            let gap = abs(Int(one.rounded()) - Int(other.rounded()))
            if gap == 0 { return nil }
            return gap < 60 ? String(localized: "\(gap) sec") : FigureText.duration(gap)
        case .longestOuting:
            let gap = abs(FriendsText.gap(one, past: other, unit: unit))
            return gap < 1 ? nil : FriendsText.distance(gap, tenths: true, unit: unit)
        }
    }

    /// "7 lb to catch Riley", "45 lb ahead of Alex", "The first is yours".
    static func headline(_ board: RecordBoard, unit: WeightUnit = .current) -> String {
        guard let mine = board.mine else {
            return String(localized: "\(board.holder.person.name) holds it")
        }
        guard let rival = board.rival else { return String(localized: "No one else has one yet") }
        guard let gap = apart(mine.entry.value, rival.entry.value, board.kind, unit: unit) else {
            return String(localized: "You and \(rival.person.name) are tied")
        }
        return rival.place < mine.place
            ? String(localized: "\(gap) to catch \(rival.person.name)")
            : String(localized: "\(gap) ahead of \(rival.person.name)")
    }

    /// Over every record: "You hold the squat record", "You hold 3 records", "Riley holds 3 records".
    static func headline(_ boards: [RecordBoard]) -> String {
        let mine = boards.filter(\.isMine)
        if mine.count == 1 { return String(localized: "You hold the \(short(mine[0])) record") }
        if mine.count > 1 { return String(localized: "You hold \(mine.count) records") }
        let held = boards.reduce(into: [String: Int]()) { $0[$1.holder.person.id, default: 0] += 1 }
        let most = boards.map(\.holder.person).max { held[$0.id, default: 0] < held[$1.id, default: 0] }
        guard let most, let count = held[most.id] else { return String(localized: "Set the first record") }
        return count == 1
            ? String(localized: "\(most.name) holds a record")
            : String(localized: "\(most.name) holds \(count) records")
    }

    /// On Today, when the lifter takes one: "You took a record from Riley".
    static func took(_ board: RecordBoard) -> String {
        board.rows.first { !$0.person.me }.map { String(localized: "You took a record from \($0.person.name)") }
            ?? taken(board)
    }

    /// When the lifter takes one: "The bench record is yours".
    static func taken(_ board: RecordBoard) -> String { String(localized: "The \(short(board)) record is yours") }

    /// "276 lb, 2 lb more than Riley", "6:42, 9 sec faster than Jo".
    static func takenBy(_ board: RecordBoard, unit: WeightUnit = .current) -> String {
        let figure = figure(board.holder.entry.value, board.kind, unit: unit)
        guard let next = board.rows.first(where: { !$0.person.me }),
            let gap = apart(board.holder.entry.value, next.entry.value, board.kind, unit: unit)
        else { return figure }
        return board.kind == .fastestMile
            ? String(localized: "\(figure), \(gap) faster than \(next.person.name)")
            : String(localized: "\(figure), \(gap) more than \(next.person.name)")
    }
}
