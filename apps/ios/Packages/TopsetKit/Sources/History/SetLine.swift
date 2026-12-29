import Foundation
import Training

/// A lift's working sets as one line per weight, "100 lb × 6, 6, 5 · 95 lb ×
/// 8", with each set's effort on a second line, "RPE 8, 8, 9" or "2, 2, 1 left". Warm-ups are
/// left out; mini sets join their set ("50 lb × 12+4+3") and drops follow
/// it ("60 lb × 9 ↓ 45 lb × 6"). Holds, carries and cardio read in their own figures, "0:55,
/// 1:05", and a lift with nothing on it in reps, "7, 6, 6 reps". Plain values, so it is tested without a screen.
nonisolated struct SetLine: Hashable, Sendable {
    /// Sets in a row at one weight.
    nonisolated struct Group: Hashable, Sendable {
        /// "100", "BW" for body weight alone among weighted sets, or nil for a hold, carry, piece of cardio or
        /// a lift with nothing on it.
        let load: String?
        /// Whether the load takes the unit after it: not for "BW".
        let hasUnit: Bool
        /// The load as a number in the lifter's unit; body weight alone is 0.
        var weight: Double { load.flatMap(Double.init) ?? 0 }
        /// "6, 6, 5", "0:55, 1:05", "500 m in 1:58".
        let figures: String
        /// Sets at this weight with reps logged.
        var done = 0
        /// "RPE 8" or "RPE 7–9"; nil when none was rated.
        var rpe: String?
        /// The group is a drop set's lighter part: it joins the one before with "↓".
        var isDrop = false
        /// The figures are reps with no weight to go with them.
        var isRepsAlone = false
        /// "7, 6, 6 reps" or "0:55, 1:05", for a group with no load.
        var alone: String {
            guard isRepsAlone else { return figures }
            return figures == "1" ? String(localized: "1 rep") : String(localized: "\(figures) reps")
        }
    }

    let groups: [Group]
    /// "RPE 8, 8, 9", "RPE 8, –, 9", or nil when no set was rated.
    let rpe: String?

    /// - Parameter columns: a hold's, carry's, cardio's or assisted lift's
    ///   columns (`DaySummary.measuredColumns`), nil for weight and reps.
    init(_ sets: [SetInput], columns: SetColumns? = nil, effort: EffortScale = .current) {
        let work = sets.filter { $0.type != .warmup }
        if let columns {
            groups =
                work.isEmpty
                ? [] : [Group(load: nil, hasUnit: false, figures: Self.list(work.map { columns.figure(of: $0) }))]
        } else {
            var runs: [[SetInput]] = []
            for set in work {
                if let last = runs.last?.last, Self.weight(last) == Self.weight(set), set.type != .drop {
                    runs[runs.count - 1].append(set)
                } else {
                    runs.append([set])
                }
            }
            let isLoaded = work.contains { Self.weight($0) != nil }
            groups = runs.map { Self.group($0, isLoaded: isLoaded, effort: effort) }
        }
        // One RPE a set: its mini sets and drops are part of it.
        let sets = work.filter { !$0.type.isPart }
        let rated = sets.contains { $0.rpe != nil }
        rpe = rated ? effort.list(sets.map(\.rpe)) : nil
    }

    /// "100 lb × 6, 6, 5 · 95 lb × 8", for VoiceOver and plain text. A
    /// drop reads after its set with "↓": "60 lb × 9 ↓ 45 lb × 6".
    var text: String {
        groups.enumerated().map { index, group in
            let text: String
            if let load = group.load {
                let unit = group.hasUnit ? " \(WeightUnit.current.symbol)" : ""
                text = "\(load)\(unit) × \(group.figures)"
            } else {
                text = group.alone
            }
            return index == 0 ? text : Self.separator(group) + text
        }
        .joined()
    }

    /// " ↓ " before a drop, " · " before any other group.
    static func separator(_ group: Group) -> String { group.isDrop ? " ↓ " : " · " }

    var isEmpty: Bool { groups.isEmpty }

    private static func list(_ figures: [String]) -> String { figures.joined(separator: ", ") }

    /// What was on the bar; a pull-up logged at 0 had nothing on it.
    private static func weight(_ set: SetInput) -> Double? { set.loadLb.flatMap { $0 > 0 ? $0 : nil } }

    /// Sets in a row at one weight as a group. A rest-pause or myo-reps
    /// mini set joins the set before with "+": "50 lb × 12+4+3".
    private static func group(_ run: [SetInput], isLoaded: Bool, effort: EffortScale) -> Group {
        let load = run.first.flatMap(weight)
        let figures = run.enumerated().map { index, set in
            let reps = set.reps.map(String.init) ?? "–"
            guard index > 0 else { return reps }
            return (set.type == .mini ? "+" : ", ") + reps
        }
        let rated = run.compactMap(\.rpe)
        let rpe = rated.min().map { low in effort.range(Bounds(min: low, max: rated.max() ?? low)) }
        return Group(
            load: load.map { loadText($0) } ?? (isLoaded ? "BW" : nil), hasUnit: load != nil, figures: figures.joined(),
            done: run.count(where: { $0.reps != nil && !$0.type.isPart }), rpe: rpe,
            isDrop: run.first?.type == .drop, isRepsAlone: !isLoaded)
    }
}
