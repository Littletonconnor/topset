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
            var runs: [(load: Double?, reps: [String])] = []
            for set in work {
                let reps = set.reps.map(String.init) ?? "–"
                if let last = runs.last, last.load == set.loadLb {
                    runs[runs.count - 1].reps.append(reps)
                } else {
                    runs.append((set.loadLb, [reps]))
                }
            }
            groups = runs.map { run in
                Group(
                    load: run.load.map { loadText($0) } ?? "BW", hasUnit: run.load != nil,
                    figures: run.reps.joined(separator: ", "))
            }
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
}
