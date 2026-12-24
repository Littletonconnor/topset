import Contracts
import Foundation

/// An AI's weekly check-in or block review. The server keeps it; the phone
/// holds a copy to show on Home and in Program › Reports. Stored fields are
/// generated from `SavedReport` in packages/schema/src/notes.ts.
extension SavedReport {
    public enum Kind: String, Sendable {
        case weekly
        case block
    }

    convenience init(_ record: SavedReportRecord) {
        self.init(id: record.id)
        reportId = record.reportID
        kindRaw = record.kind
        periodFrom = record.period.from
        periodTo = record.period.to
        periodLabel = record.period.label
        headline = record.sections.headline
        liftsData = Diagnostics.attempt { try JSONEncoder().encode(record.sections.lifts) }
        volume = record.sections.volume
        recovery = record.sections.recovery
        carryForward = record.sections.carryForward
        next = record.sections.next
        figuresData = record.figures
        proposalId = record.proposalID
        author = record.author
        createdAt = record.createdAt
    }

    public var kind: Kind { Kind(rawValue: kindRaw) ?? .weekly }

    /// The AI's comment on each lift, in its order.
    public var lifts: [SavedReportRecord.Lift] {
        liftsData.flatMap { data in
            Diagnostics.attempt { try JSONDecoder().decode([SavedReportRecord.Lift].self, from: data) }
        } ?? []
    }

    /// "Weekly recap" or "Program recap".
    public var kindTitle: String {
        switch kind {
        case .weekly: String(localized: "Weekly recap")
        case .block: String(localized: "Program recap")
        }
    }
}
