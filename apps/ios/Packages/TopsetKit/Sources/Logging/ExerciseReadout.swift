import Training

/// How an exercise reads mid-workout, in Topset's notation: the target on
/// the set ("Target 4–6 reps @ 8"), last time ("230 × 6 · 6 · 5 · 5"), and
/// the top set. Pure, so the page only lays out strings.
enum ExerciseReadout {
    /// "235 × 6", "– × 6" before a weight is typed, "45 s" for timed work.
    static func set(loadLb: Double?, reps: Int?, timed: Bool = false, added: Bool = false) -> String {
        if timed { return reps.map { "\($0) s" } ?? "–" }
        let count = reps.map(String.init) ?? "–"
        guard let loadLb, !added || loadLb > 0 else { return "\(count) reps" }
        return added ? "+\(loadText(loadLb)) × \(count)" : "\(loadText(loadLb)) × \(count)"
    }

    /// "Target 4–6 reps @ 8", "Target 8–10 reps @ 7–8", or nil with no plan.
    /// The set card's label: "Set 2 of 4" for a working set, "Warm-up" for a
    /// set that is not among the working sets.
    static func cardLabel(index: Int?, of count: Int) -> String {
        guard let index else { return "Warm-up" }
        return "Set \(index + 1) of \(count)"
    }

    static func target(reps: Bounds?, rpe: Bounds?) -> String? {
        guard let reps else { return rpe.map { "Target \(Self.rpe($0))" } }
        let range = range(reps)
        let effort = rpe.map { " \(Self.rpe($0))" } ?? ""
        return "Target \(range) \(range == "1" ? "rep" : "reps")\(effort)"
    }

    /// For a set planned by effort rather than weight: what the RPE means.
    /// RPE 7–8 → "Pick a weight that leaves 2–3 reps in the tank".
    static func effortHint(rpe: Bounds) -> String {
        let most = RPE.repsInReserve(rpe.min)
        let fewest = RPE.repsInReserve(rpe.max)
        if most <= 0 { return "Go until you can't do another rep" }
        let reps =
            fewest == most ? decimalText(most) : "\(decimalText(max(0, fewest)))–\(decimalText(most))"
        let word = reps == "1" ? "rep" : "reps"
        return "Pick a weight that leaves \(reps) \(word) in the tank"
    }

    /// "230 × 6 · 6 · 5 · 5" when the weight held, else "230 × 6 · 225 × 5".
    static func line(_ sets: [SetInput], added: Bool = false) -> String? {
        let working = sets.filter { $0.type != .warmup && $0.reps != nil }
        guard let first = working.first else { return nil }
        var parts = [set(loadLb: first.loadLb, reps: first.reps, added: added)]
        for (previous, current) in zip(working, working.dropFirst()) {
            let sameLoad = previous.loadLb == current.loadLb
            let reps = current.reps.map(String.init) ?? "–"
            parts.append(sameLoad ? reps : set(loadLb: current.loadLb, reps: current.reps, added: added))
        }
        return parts.joined(separator: " · ")
    }

    /// The working set at `index` last time, "230 × 6", or nil past the end.
    static func last(_ index: Int, of sets: [SetInput], added: Bool = false) -> String? {
        let working = sets.filter { $0.type != .warmup }
        guard index >= 0, index < working.count, working[index].reps != nil else { return nil }
        return set(loadLb: working[index].loadLb, reps: working[index].reps, added: added)
    }

    /// The heaviest set, then the most reps at that weight.
    static func top(_ sets: [SetInput]) -> SetInput? {
        sets.filter { $0.type != .warmup && ($0.loadLb ?? 0) > 0 && ($0.reps ?? 0) > 0 }.max { lhs, rhs in
            lhs.loadLb == rhs.loadLb ? (lhs.reps ?? 0) < (rhs.reps ?? 0) : (lhs.loadLb ?? 0) < (rhs.loadLb ?? 0)
        }
    }

    /// "RPE 8–9" across a session's rated sets, or nil when none were rated.
    static func effort(_ sets: [SetInput]) -> String? {
        let rated = sets.compactMap { $0.rpe.flatMap(RPE.whole) }
        guard let low = rated.min(), let high = rated.max() else { return nil }
        return low == high ? "RPE \(decimalText(low))" : "RPE \(decimalText(low))–\(decimalText(high))"
    }

    private static func range(_ bounds: Bounds) -> String {
        let low = Int(bounds.min)
        let high = Int(bounds.max)
        return low == high ? "\(low)" : "\(low)–\(high)"
    }

    private static func rpe(_ bounds: Bounds) -> String {
        let high = decimalText(bounds.max)
        return bounds.min == bounds.max ? "@ \(high)" : "@ \(decimalText(bounds.min))–\(high)"
    }
}
