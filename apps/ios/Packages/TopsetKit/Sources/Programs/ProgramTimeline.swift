import Contracts
import DesignSystem
import Foundation
import Store

/// One program's history as the change log draws it: every version, newest
/// first, and the "this week only" changes in between. Each row says who,
/// what changed and when, and carries one tag at most: Current or Undone.
struct ProgramTimeline {
    struct Row: Identifiable, Hashable {
        enum Tag: Hashable {
            case current
            case undone
        }

        enum Target: Hashable {
            /// A version: tap opens what it changed.
            case version(Int)
            /// A change for one week: tap offers to undo it.
            case week(entryID: String)
        }

        let id: String
        let at: Date
        let who: ReviewAuthor.Who
        let title: String
        let meta: String
        let tag: Tag?
        let target: Target
        let canUndo: Bool
    }

    let rows: [Row]

    init(program: Program, entries: [ChangeEntry], now: Date = .now, calendar: Calendar = .current) {
        let mine = entries.filter { $0.programID == program.id }
        let current = program.status == .active ? program.current?.number : nil
        var rows: [Row] = program.versions.map { version in
            let entry = mine.first {
                $0.afterVersion == version.number && ($0.action == .versionCreated || $0.action == .programCreated)
            }
            let when = Self.when(version.createdAt, now: now, calendar: calendar)
            return Self.row(version, entry: entry, current: current, when: when)
        }
        for entry in mine where entry.action == .overrideAdded || entry.action == .adjustmentAccepted {
            let when = Self.when(entry.at, now: now, calendar: calendar)
            rows.append(
                Row(
                    id: entry.id, at: entry.at, who: Self.who(entry.actorName), title: entry.detail,
                    meta: "\(entry.actorName) · \(when) · this week only", tag: entry.revertedAt == nil ? nil : .undone,
                    target: .week(entryID: entry.id), canUndo: entry.isUndoable))
        }
        self.rows = rows.sorted { $0.at > $1.at }
    }

    private static func row(_ version: ProgramVersion, entry: ChangeEntry?, current: Int?, when: String) -> Row {
        let isUndo = version.summary.hasPrefix("Back to version")
        var meta = [
            version.authorName, when(version.createdAt, now: now, calendar: calendar), "version \(version.number)",
        ]
        if version.authorName != Actor.you.name {
            meta.append(version.editedByUser ? "edited by you" : "you accepted")
        }
        let tag: Row.Tag? =
            version.number == current ? .current : entry?.revertedAt != nil ? .undone : nil
        return Row(
            id: version.id, at: version.createdAt, who: isUndo ? .undo : who(version.authorName),
            title: version.number == 1 ? "Built the program" : version.summary,
            meta: meta.joined(separator: " · "), tag: tag, target: .version(version.number),
            canUndo: entry?.isUndoable ?? false)
    }

    static func who(_ name: String) -> ReviewAuthor.Who {
        name == Actor.you.name ? .you : .ai(name)
    }

    /// "today at 8:04", "yesterday at 7:42", "Dec 11".
    static func when(_ date: Date, now: Date, calendar: Calendar) -> String {
        let time = date.formatted(.dateTime.hour().minute())
        if calendar.isDate(date, inSameDayAs: now) { return "today at \(time)" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
            calendar.isDate(date, inSameDayAs: yesterday)
        {
            return "yesterday at \(time)"
        }
        return date.formatted(.dateTime.month(.abbreviated).day())
    }
}
