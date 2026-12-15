import Foundation

/// A topic an info sheet explains: written once, opened from every screen
/// that shows it, so two screens never explain it two ways. Each one leads
/// with the answer, keeps every section to two sentences, and stays under
/// 120 words before its sources. The words live in `InfoCopy`.
public enum InfoTopic: String, CaseIterable, Identifiable, Sendable {
    /// Weekly hard sets per muscle against each muscle's band.
    case weeklySets
    /// Reps in reserve, the effort scale every set can carry.
    case rpe
    /// Double progression and the other rules that move weights.
    case progression
    /// The planned light week in a program.
    case deload
    /// Estimated one-rep max, the number every lift's trend is drawn in.
    case e1rm
    /// Plates owned in pairs, and how suggested weights round to them.
    case plates
    /// What a connected AI reads, drafts and never touches.
    case aiAccess
    /// Program versions, who made each, and undo.
    case versions
    /// The morning check-in an AI runs for Home.
    case checkIns

    public var id: String { rawValue }

    /// The sheet's words.
    var copy: InfoCopy {
        switch self {
        case .weeklySets: .weeklySets
        case .rpe: .rpe
        case .progression: .progression
        case .deload: .deload
        case .e1rm: .e1rm
        case .plates: .plates
        case .aiAccess: .aiAccess
        case .versions: .versions
        case .checkIns: .checkIns
        }
    }

    /// The topic as the screen names it, and the sheet's title.
    public var title: String { copy.title }

    /// One or two short sentences a lifter could stop reading after.
    public var answer: String { copy.answer }

    /// Up to three short sections: what counts, why, and what to do outside it.
    public var sections: [InfoSection] { copy.sections }

    /// The research behind the answer. Empty when the topic explains Topset
    /// itself rather than a training claim.
    public var sources: [InfoSource] { copy.sources }

    /// Words in the answer and sections, the part a lifter reads before the sources.
    public var wordCount: Int {
        ([answer] + sections.flatMap { [$0.label, $0.text] })
            .map { $0.split(whereSeparator: \.isWhitespace).count }
            .reduce(0, +)
    }
}

/// The words of one info sheet.
struct InfoCopy {
    let title: String
    let answer: String
    let sections: [InfoSection]
    let sources: [InfoSource]
}

/// A small-caps label and at most two sentences under it.
public struct InfoSection: Hashable, Sendable {
    public let label: String
    public let text: String

    public init(_ label: String, _ text: String) {
        self.label = label
        self.text = text
    }
}

/// A paper an info sheet rests on: who, when and where, opening in Safari.
public struct InfoSource: Hashable, Sendable {
    public let authors: String
    public let detail: String
    public let url: URL?

    public init(_ authors: String, _ detail: String, _ url: String) {
        self.authors = authors
        self.detail = detail
        self.url = URL(string: url)
    }
}
