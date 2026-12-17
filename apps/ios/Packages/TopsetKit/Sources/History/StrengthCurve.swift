import Foundation
import Store
import Training

/// What a lift's Weights and reps section draws, worked out once from its
/// history: the heaviest weight done at each rep count, the curve the est.
/// max predicts (which meets the left edge at the est. max itself), the sets
/// of the last three months, the bests as of a point the lifter picks, the
/// record nearest to falling, and the heaviest weights. Plain values, so
/// every state is tested without a screen.
nonisolated struct StrengthCurve: Hashable, Sendable {
    /// What the grey line compares against: the bests as of then.
    enum Compare: String, CaseIterable, Hashable, Sendable, Identifiable {
        case threeMonths, sixMonths, year, twoYears, first
        var id: Self { self }
    }

    /// The heaviest weight at one rep count.
    nonisolated struct Point: Hashable, Sendable, Identifiable {
        let reps: Int
        let loadLb: Double
        /// Beat an earlier best in the last three weeks: gold.
        var isNew = false
        var id: Int { reps }
    }

    /// Working sets of the last three months at one weight and rep count.
    nonisolated struct Cloud: Hashable, Sendable, Identifiable {
        let reps: Int
        let loadLb: Double
        let sets: Int
        var id: String { "\(reps)-\(loadLb)" }
    }

    /// The bests as of one point back, and the sentence that compares them.
    nonisolated struct Then: Hashable, Sendable {
        let points: [Point]
        /// "Up 10 to 20 lb at each rep count in 6 months."
        let text: String
        let up: Bool
    }

    /// One more rep at a weight already lifted, where that beats the best for the count.
    nonisolated struct Next: Hashable, Sendable {
        let loadLb: Double
        let reps: Int
        /// The best for that many reps or more now; nil when never done.
        let bestLb: Double?
    }

    /// A heavy weight: how many working sets, the most reps, and when last.
    nonisolated struct Weight: Hashable, Sendable, Identifiable {
        let loadLb: Double
        let sets: Int
        let bestReps: Int
        let last: Date
        /// "last Dec 7", built once.
        let lastText: String
        var id: Double { loadLb }
    }

    /// Rep counts on the curve: past 10, an estimate from reps says little about strength.
    static let reps = 1...10
    /// A best set this recently is new.
    static let newDays = 21
    /// The grey dots cover this many days.
    static let cloudDays = 91
    /// Weights listed under Your heaviest weights.
    static let weightsShown = 3

    /// The best of the last three sessions, as Your max shows it.
    let estMaxLb: Double?
    /// "Est. max 436", built once.
    let estMaxText: String?
    let bests: [Point]
    let predicted: [Point]
    let cloud: [Cloud]
    /// The points back the history reaches, oldest last, each with its line and sentence.
    let then: [Compare: Then]
    let options: [Compare]
    let next: Next?
    let weights: [Weight]
    /// The weight axis, in pounds.
    let range: ClosedRange<Double>
    /// What VoiceOver reads for the chart.
    let spoken: String

    /// - Parameter now: today, for the comparisons and the last three months.
    init(_ history: ExerciseHistory, now: Date = .now) {
        let calendar = Calendar.current
        let sets = Self.sets(history)
        let latest = history.sessions.first?.date ?? now
        estMaxLb = history.steps(since: .distantPast).last?.trendLb
        estMaxText = estMaxLb.map { "Est. max \(loadText($0, whole: true))" }
        bests = Self.bests(sets, newSince: calendar.date(byAdding: .day, value: -Self.newDays, to: latest) ?? latest)
        predicted =
            estMaxLb.map { max in
                Self.reps.map { Point(reps: $0, loadLb: E1RM.loadForReps(e1rmLb: max, reps: $0, rir: 0)) }
            } ?? []
        let since = calendar.date(byAdding: .day, value: -Self.cloudDays, to: now) ?? now
        cloud = Self.cloud(sets.filter { $0.date >= since })
        var then: [Compare: Then] = [:]
        if let first = history.sessions.last?.date {
            for option in Compare.allCases {
                let cutoff = option.date(now: now, first: first, calendar: calendar)
                guard cutoff >= first, cutoff < latest else { continue }
                let old = Self.bests(sets.filter { $0.date <= cutoff }, newSince: .distantFuture)
                if let text = Self.compare(now: bests, then: old, span: option.span) {
                    then[option] = Then(points: old, text: text.words, up: text.up)
                }
            }
        }
        self.then = then
        options = Compare.allCases.filter { then[$0] != nil }
        next = Self.next(bests)
        weights = Self.weights(sets)
        let loads = bests.map(\.loadLb) + cloud.map(\.loadLb) + then.values.flatMap { $0.points.map(\.loadLb) }
        range = Self.range(loads + [estMaxLb ?? 0].filter { $0 > 0 })
        spoken = bests.map { "\($0.reps) reps, best \(loadLabel($0.loadLb))" }.joined(separator: ". ")
    }

    /// The comparison shown first: a year back when the history reaches it, else the furthest back it does.
    var defaultCompare: Compare? {
        options.contains(.year) ? .year : options.last
    }

    /// "Next record: 335 × 8" and "Your best for 8 is 325."
    var nextText: (title: String, detail: String)? {
        guard let next else { return nil }
        let detail =
            next.bestLb.map { "Your best for \(next.reps) is \(loadText($0))." } ?? "Your first set of \(next.reps)."
        return ("Next record: \(loadText(next.loadLb)) × \(next.reps)", detail)
    }
}

nonisolated extension StrengthCurve {
    /// Builds the curve off the main actor.
    @concurrent
    static func make(_ history: ExerciseHistory, now: Date = .now) async -> StrengthCurve {
        StrengthCurve(history, now: now)
    }
}
