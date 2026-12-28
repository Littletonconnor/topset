import Contracts
import Foundation
import Synchronization

/// What a draft's `ProposalCard` shows: its own name as the title, what kind
/// of draft it is, and the facts that go on the meta line.
///
/// The title and meta line come from the stored record, which is JSON, so
/// they are read once per draft revision and kept: a card's `body` never
/// decodes it (RFC 0008).
extension Proposal {
    struct CardFacts: Sendable {
        let title: String
        let meta: String?
        var lift: String?
    }

    /// One entry per draft revision seen; drafts are few and small.
    private static let cardCache = Mutex<[String: CardFacts]>([:])

    /// The draft's name. A new program's title is the program's name; drafts
    /// from before the server stopped adding ", 8 weeks" lose the suffix
    /// here, because the meta line says it.
    public var cardTitle: String { cardFacts.title }

    /// The facts under a new program's title: "8 weeks · 5 days a week".
    public var cardMeta: String? { cardFacts.meta }

    /// The lift a new program opens with, for its picture.
    public var cardLift: String? { cardFacts.lift }

    /// Lowercase, after the AI's name: "Claude · new program".
    public var cardKind: String {
        switch kind {
        case .newProgram: String(localized: "new program")
        case .programChange: String(localized: "change")
        case .sessionAdjustment: String(localized: "workout change")
        }
    }

    var cardFacts: CardFacts {
        // A change's title is already its own; only a new program reads the record.
        guard kind == .newProgram else { return CardFacts(title: title, meta: nil) }
        let key = "\(id)#\(revision)#\(title)"
        if let cached = Self.cardCache.withLock({ $0[key] }) { return cached }
        let facts = Self.facts(title: title, payload: record?.payload)
        Self.cardCache.withLock { $0[key] = facts }
        return facts
    }

    static func facts(title: String, payload: ProposalRecord.Payload?) -> CardFacts {
        guard case .newProgram(let spec)? = payload else { return CardFacts(title: title, meta: nil) }
        let name = title == "\(spec.name), \(spec.weeks) weeks" ? spec.name : title
        let line = spec.phases.isEmpty ? meta(weeks: spec.weeks, days: spec.days.count) : meta(phases: spec.phases)
        return CardFacts(title: name, meta: line, lift: spec.leadLift)
    }

    /// "11 weeks · 3 phases": a program of several says how long all of them take.
    private static func meta(phases: [PlanPhase]) -> String {
        "\(span(phases.reduce(0) { $0 + $1.weeks })) · \(String(localized: "\(phases.count) phases"))"
    }

    private static func span(_ weeks: Int) -> String {
        weeks == 1 ? String(localized: "1 week") : String(localized: "\(weeks) weeks")
    }

    static func meta(weeks: Int, days: Int) -> String {
        let often = days == 1 ? String(localized: "1 day a week") : String(localized: "\(days) days a week")
        return "\(span(weeks)) · \(often)"
    }
}
