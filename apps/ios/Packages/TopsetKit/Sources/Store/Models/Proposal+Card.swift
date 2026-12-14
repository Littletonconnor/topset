import Contracts
import Foundation

/// What a draft's `ProposalCard` shows: its own name as the title, what kind
/// of draft it is, and the facts that go on the meta line.
extension Proposal {
    /// The draft's name. A new program's title is the program's name; drafts
    /// from before the server stopped adding ", 8 weeks" lose the suffix
    /// here, because the meta line says it.
    public var cardTitle: String {
        guard case .newProgram(let spec)? = record?.payload, title == "\(spec.name), \(spec.weeks) weeks" else {
            return title
        }
        return spec.name
    }

    /// Lowercase, after the AI's name: "Claude · new program".
    public var cardKind: String {
        switch kind {
        case .newProgram: String(localized: "new program")
        case .programChange: String(localized: "change")
        case .sessionAdjustment: String(localized: "workout change")
        }
    }

    /// The facts under a new program's title: "8 weeks · 5 days a week".
    public var cardMeta: String? {
        guard case .newProgram(let spec)? = record?.payload else { return nil }
        return Self.meta(weeks: spec.weeks, days: spec.days.count)
    }

    static func meta(weeks: Int, days: Int) -> String {
        let span = weeks == 1 ? String(localized: "1 week") : String(localized: "\(weeks) weeks")
        let often = days == 1 ? String(localized: "1 day a week") : String(localized: "\(days) days a week")
        return "\(span) · \(often)"
    }
}
