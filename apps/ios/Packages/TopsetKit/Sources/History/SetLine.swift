import Foundation
import Training

/// A lift's working sets as one line per weight, "100 lb × 6, 6, 5 · 95 lb ×
/// 8", with each set's RPE on a second line, "RPE 8, 8, 9". Warm-ups are
/// left out. Holds, carries and cardio read in their own figures, "0:55,
/// 1:05". Plain values, so it is tested without a screen.
nonisolated struct SetLine: Hashable, Sendable {
    /// Sets in a row at one weight.
    nonisolated struct Group: Hashable, Sendable {
        /// "100", "BW", or nil for a hold, carry or piece of cardio.
        let load: String?
        /// Whether the load takes the unit after it: not for "BW".
        let hasUnit: Bool
        /// "6, 6, 5", "0:55, 1:05", "500 m in 1:58".
        let figures: String
        /// Sets at this weight with reps logged.
        var done = 0
        /// "8" when every set had the same reps, else `figures`.
        var reps = ""
        /// "RPE 8" or "RPE 7–9"; nil when none was rated.
        var rpe: String?
    }

    let groups: [Group]
    /// "RPE 8, 8, 9", "RPE 8, –, 9", or nil when no set was rated.
    let rpe: String?

    /// - Parameter columns: a hold's, carry's, cardio's or assisted lift's
    ///   columns (`DaySummary.measuredColumns`), nil for weight and reps.
    init(_ sets: [SetInput], columns: SetColumns? = nil) {
        let work = sets.filter { $0.type != .warmup }
        if let columns {
            groups =
                work.isEmpty
                ? [] : [Group(load: nil, hasUnit: false, figures: Self.list(work.map { columns.figure(of: $0) }))]
        } else {
            var runs: [[SetInput]] = []
            for set in work {
                if let last = runs.last?.last, last.loadLb == set.loadLb {
                    runs[runs.count - 1].append(set)
                } else {
                    runs.append([set])
                }
            }
            groups = runs.map(Self.group)
        }
        let rated = work.contains { $0.rpe != nil }
        rpe = rated ? "RPE " + work.map { $0.rpe.map(decimalText) ?? "–" }.joined(separator: ", ") : nil
    }

    /// "100 lb × 6, 6, 5 · 95 lb × 8", for VoiceOver and plain text.
    var text: String {
        groups.map { group in
            guard let load = group.load else { return group.figures }
            let unit = group.hasUnit ? " \(WeightUnit.current.symbol)" : ""
            return "\(load)\(unit) × \(group.figures)"
        }
        .joined(separator: " · ")
    }

    var isEmpty: Bool { groups.isEmpty }

    private static func list(_ figures: [String]) -> String { figures.joined(separator: ", ") }

    /// Sets in a row at one weight as a group.
    private static func group(_ run: [SetInput]) -> Group {
        let load = run.first?.loadLb
        let reps = run.map { $0.reps.map(String.init) ?? "–" }
        let rated = run.compactMap(\.rpe)
        let rpe = rated.min().map { low in
            let high = rated.max() ?? low
            return "RPE " + (low == high ? decimalText(low) : "\(decimalText(low))–\(decimalText(high))")
        }
        return Group(
            load: load.map { loadText($0) } ?? "BW", hasUnit: load != nil, figures: list(reps),
            done: run.count(where: { $0.reps != nil }), reps: Set(reps).count == 1 ? reps[0] : list(reps), rpe: rpe)
    }
}
