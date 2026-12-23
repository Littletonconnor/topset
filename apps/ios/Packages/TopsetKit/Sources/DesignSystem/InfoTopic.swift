import Foundation

/// A topic an info sheet explains: written once, opened from every screen
/// that shows it, so two screens never explain it two ways. Only the three
/// ideas a new lifter cannot guess from a label have one; every other header
/// says enough in its own words. Each one leads
/// with the answer, keeps every section to two sentences, and stays under
/// 120 words before its sources. The words live in `InfoCopy`.
public enum InfoTopic: String, CaseIterable, Identifiable, Sendable {
    /// Weekly hard sets per muscle against each muscle's band.
    case weeklySets
    /// Reps in reserve, the effort scale every set can carry.
    case rpe
    /// Double progression and the other rules that move weights.
    case progression

    public var id: String { rawValue }

    /// The sheet's words.
    var copy: InfoCopy {
        switch self {
        case .weeklySets: .weeklySets
        case .rpe: .rpe
        case .progression: .progression
        }
    }

    /// The lift its sheet opens on.
    var liftID: String {
        switch self {
        case .weeklySets: "dumbbell-curl"
        case .rpe: "back-squat"
        case .progression: "deadlift"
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
