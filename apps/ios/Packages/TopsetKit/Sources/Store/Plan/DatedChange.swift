import Contracts
import Foundation

/// One program day as one dated week changed it: a rest day, a day moved to
/// another date, or a lighter or otherwise changed session. Home and History
/// read these, so the day an AI or the lifter changed shows on its date with
/// the reason, the same way the program's Day screen shows it.
public struct DatedChange: Equatable, Identifiable, Sendable {
    public enum Kind: Equatable, Sendable {
        /// Not done that week.
        case rest
        /// Runs on this date instead, at midnight here.
        case moved(Date)
        /// Runs on its day with changes: lighter, fewer sets, a swap.
        case changed
    }

    public let week: Int
    public let dayKey: String
    /// "Lower A".
    public let name: String
    /// The date the program planned it on; nil for a program on any days.
    public let plannedOn: Date?
    public let kind: Kind
    /// "Rest day", "Moved to Sat, Dec 19", "Lighter day", or each change: "Back Squat: load −10%".
    public let summary: String
    /// Lifts joined from a missed day and nothing else changed: each says so itself where it is listed.
    public let onlyAdds: Bool
    /// The lifter's words, as their AI sent them; nil for the lifter's own change.
    public let reason: String?
    /// The AI that proposed it, or nil for the lifter's own.
    public let author: String?

    public init(
        week: Int, dayKey: String, name: String, plannedOn: Date?, kind: Kind, summary: String,
        onlyAdds: Bool = false, reason: String? = nil, author: String? = nil
    ) {
        self.week = week
        self.dayKey = dayKey
        self.name = name
        self.plannedOn = plannedOn
        self.kind = kind
        self.summary = summary
        self.onlyAdds = onlyAdds
        self.reason = reason
        self.author = author
    }

    public var id: String { "\(week)/\(dayKey)" }

    /// Where the session runs after the change: nil on a rest day.
    public var runsOn: Date? {
        switch kind {
        case .rest: nil
        case .moved(let date): date
        case .changed: plannedOn
        }
    }

    /// "Zero sleep, lighter day" with who sent it: "Claude: Zero sleep, lighter day".
    public var reasonLine: String? {
        guard let reason, !reason.isEmpty else { return nil }
        return author.map { "\($0): \(reason)" } ?? reason
    }

    /// What a day's changes add up to: rest, moved (the last move wins), or changed.
    @MainActor
    public static func kind(of changes: [AdjustOp]) -> Kind {
        var kind = Kind.changed
        for change in changes {
            switch change {
            case .skipDay: return .rest
            case .moveDay(let to): if let date = ProgramBook.date(from: to) { kind = .moved(date) }
            default: break
            }
        }
        return kind
    }

    static func onlyAdds(_ changes: [AdjustOp]) -> Bool {
        !changes.isEmpty
            && changes.allSatisfy {
                if case .addFromDay = $0 { return true }
                return false
            }
    }

    /// "Rest day", "Moved to Fri, Dec 18", "Lighter day", "Heavier day"; else
    /// each change in words, "Pull-Up → Lat Pulldown".
    /// - Parameter days: the program's days, which name a lift added from another day.
    @MainActor
    public static func summary(of changes: [AdjustOp], in day: ProgramDay, days: [ProgramDay] = []) -> String {
        if case .moved(let date) = kind(of: changes) {
            let text = date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
            return String(localized: "Moved to \(text)")
        }
        var lighter = 0
        for change in changes {
            switch change {
            case .skipDay: return String(localized: "Rest day")
            case .scaleLoad(nil, let pct): lighter += pct < 0 ? 1 : -1
            case .changeSets(nil, let delta): lighter += delta < 0 ? 1 : -1
            default: return ProgramBook.summary(of: changes, in: day, days: days)
            }
        }
        if lighter == changes.count { return String(localized: "Lighter day") }
        if -lighter == changes.count { return String(localized: "Heavier day") }
        return ProgramBook.summary(of: changes, in: day, days: days)
    }
}
