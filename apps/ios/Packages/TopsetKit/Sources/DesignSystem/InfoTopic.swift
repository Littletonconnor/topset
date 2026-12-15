import Foundation

/// One explanation the app writes once and opens from every place the topic
/// appears, behind an ⓘ button: the answer first, a few short parts, then
/// the research it rests on. Topset writes these, never an AI, so they read
/// the same for a lifter who has none.
public enum InfoTopic: String, CaseIterable, Identifiable, Sendable {
    /// Weekly hard sets per muscle against each muscle's band.
    case weeklySets

    public var id: String { rawValue }

    /// The answer: plain text around one bold phrase, the number to remember.
    public struct Answer: Hashable, Sendable {
        public let lead: String
        public let bold: String
        public let tail: String

        /// The whole sentence, as VoiceOver and tests read it.
        public var text: String { lead + bold + tail }
    }

    /// A labelled paragraph under the answer.
    public struct Part: Hashable, Sendable, Identifiable {
        public let label: String
        public let body: String
        public var id: String { label }
    }

    /// A paper the answer rests on, opened in Safari.
    public struct Source: Hashable, Sendable, Identifiable {
        public let authors: String
        public let detail: String
        public let address: String
        public var id: String { address }
        public var url: URL? { URL(string: address) }
    }

    /// The sheet's title, as the screen names the topic.
    public var title: String {
        switch self {
        case .weeklySets: "Sets per muscle"
        }
    }

    /// What VoiceOver says for the ⓘ button.
    public var buttonLabel: String {
        switch self {
        case .weeklySets: "About sets per muscle"
        }
    }

    /// One or two sentences a lifter could stop reading after.
    public var answer: Answer {
        switch self {
        case .weeklySets:
            Answer(
                lead: "Give each muscle ", bold: "6 to 16 hard sets",
                tail: " a week. Land inside its shaded band and you’re doing enough to grow.")
        }
    }

    public var parts: [Part] {
        switch self {
        case .weeklySets:
            [
                Part(
                    label: "What counts",
                    body: "Any working set you finish with 3 reps or fewer left, RPE 7 or harder. "
                        + "Sets you don’t rate count too; warm-ups don’t. "
                        + "When a muscle only helps, like triceps on bench, it gets half a set."),
                Part(
                    label: "Why the bands differ",
                    body: "Your back takes the most work, 10 to 16 sets. Hamstrings, glutes and calves already get "
                        + "worked by squats and deadlifts, so 6 to 12 of their own is plenty."),
                Part(
                    label: "Under or over",
                    body: "Under the band? Add a set or two for that muscle next week. Over it? Fine for a few weeks "
                        + "while you’re recovering well, then pull back. Training for strength, the low end is enough."),
            ]
        }
    }

    public var sources: [Source] {
        switch self {
        case .weeklySets:
            [
                Source(
                    authors: "Schoenfeld, Ogborn & Krieger", detail: "2017 · Journal of Sports Sciences · 15 studies",
                    address: "https://doi.org/10.1080/02640414.2016.1210197"),
                Source(
                    authors: "Schoenfeld et al.", detail: "2019 · Medicine & Science in Sports & Exercise",
                    address: "https://pmc.ncbi.nlm.nih.gov/articles/PMC6303131"),
                Source(
                    authors: "Baz-Valle et al.", detail: "2022 · Journal of Human Kinetics",
                    address: "https://pmc.ncbi.nlm.nih.gov/articles/PMC8884877"),
                Source(
                    authors: "Pelland et al.", detail: "2024 · SportRxiv preprint · 67 studies",
                    address: "https://sportrxiv.org/index.php/server/preprint/view/460"),
            ]
        }
    }
}
