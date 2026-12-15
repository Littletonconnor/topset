import Foundation

/// A topic an info sheet explains: written once here, opened from every
/// screen that shows it, so two screens never explain it two ways. Each one
/// leads with the answer, keeps every section to two sentences, and stays
/// under 120 words before its sources.
public enum InfoTopic: String, CaseIterable, Identifiable, Sendable {
    /// Weekly hard sets per muscle against each muscle's band.
    case weeklySets

    public var id: String { rawValue }

    /// The topic as the screen names it, and the sheet's title.
    public var title: String {
        switch self {
        case .weeklySets: String(localized: "Sets per muscle")
        }
    }

    /// One or two short sentences a lifter could stop reading after.
    public var answer: String {
        switch self {
        case .weeklySets:
            String(
                localized:
                    "Give most muscle groups 6 to 16 hard sets a week, arms and shoulders more. Land inside the shaded band and you're doing enough to grow."
            )
        }
    }

    /// Up to three short sections: what counts, why, and what to do outside it.
    public var sections: [InfoSection] {
        switch self {
        case .weeklySets:
            [
                InfoSection(
                    String(localized: "What counts"),
                    String(
                        localized:
                            "Any working set at RPE 7 or harder, 3 reps or fewer left; unrated sets count too, warm-ups don't. A muscle that only helps, like triceps on bench, gets half a set."
                    )
                ),
                InfoSection(
                    String(localized: "Why the bands differ"),
                    String(
                        localized:
                            "Arms hold biceps and triceps, 8 to 14 sets each, so 16 to 28 together; shoulders hold three delts, 18 to 36. Hamstrings, glutes and calves already work in squats and deadlifts, so 6 to 12 of their own is plenty."
                    )
                ),
                InfoSection(
                    String(localized: "Under or over"),
                    String(
                        localized:
                            "Under it, add a set or two next week; for strength alone, the low end is enough. Over it works for a few weeks if you recover well, then pull back."
                    )
                ),
            ]
        }
    }

    /// The research behind the answer, newest claims last. Empty when the
    /// topic explains Topset itself rather than a training claim.
    public var sources: [InfoSource] {
        switch self {
        case .weeklySets:
            [
                InfoSource(
                    "Schoenfeld, Ogborn & Krieger", "2017 · Journal of Sports Sciences · 15 studies",
                    "https://doi.org/10.1080/02640414.2016.1210197"),
                InfoSource(
                    "Schoenfeld et al.", "2019 · Medicine & Science in Sports & Exercise",
                    "https://pmc.ncbi.nlm.nih.gov/articles/PMC6303131"),
                InfoSource(
                    "Baz-Valle et al.", "2022 · Journal of Human Kinetics",
                    "https://pmc.ncbi.nlm.nih.gov/articles/PMC8884877"),
                InfoSource(
                    "Pelland et al.", "2024 · SportRxiv preprint · 67 studies",
                    "https://sportrxiv.org/index.php/server/preprint/view/460"),
            ]
        }
    }

    /// Words in the answer and sections, the part a lifter reads before the sources.
    public var wordCount: Int {
        ([answer] + sections.flatMap { [$0.label, $0.text] })
            .map { $0.split(whereSeparator: \.isWhitespace).count }
            .reduce(0, +)
    }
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
