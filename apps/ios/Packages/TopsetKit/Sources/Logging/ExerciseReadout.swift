import Training

/// How an exercise reads mid-workout, in Topset's notation: the target on
/// the set ("Target 4–6 reps @ 8"), last time ("230 × 6 · 6 · 5 · 5"), and
/// the top set. Pure, so the page only lays out strings.
enum ExerciseReadout {
    /// "235 × 6", "– × 6" before a weight is typed.
    static func set(loadLb: Double?, reps: Int?, added: Bool = false) -> String {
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

    /// "8" or "7–8": the effort a plan asks for, with no "@", as the set
    /// card's RPE field shows it before one is logged.
    static func targetRPE(_ rpe: Bounds?) -> String? {
        rpe.map { range in
            range.min == range.max ? decimalText(range.max) : "\(decimalText(range.min))–\(decimalText(range.max))"
        }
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

    /// Last time in the lift's own columns: a lift in reps reads as `line`
    /// does; a hold "0:45 · 0:40", a carry "70 × 40 yd · 70 × 40 yd", one
    /// rower piece "500 m in 1:58 · 1:58 /500 m".
    static func line(_ sets: [SetInput], columns: SetColumns) -> String? {
        if columns.columns.contains(.reps), !columns.columns.contains(.load(.assist)) {
            return line(sets, added: columns.columns.contains(.load(.added)))
        }
        let working = sets.filter { $0.type != .warmup && columns.isComplete($0, needsWeight: false) }
        guard !working.isEmpty else { return nil }
        var parts = working.map { columns.figure(of: $0) }
        if columns.isCardio, working.count == 1, let pace = pace(working[0], columns: columns) { parts.append(pace) }
        return parts.joined(separator: " · ")
    }

    /// The working set at `index` last time in the lift's columns, or nil past the end.
    static func last(_ index: Int, of sets: [SetInput], columns: SetColumns) -> String? {
        let working = sets.filter { $0.type != .warmup }
        guard index >= 0, index < working.count, columns.isComplete(working[index], needsWeight: false) else {
            return nil
        }
        return columns.figure(of: working[index])
    }

    /// "1:58 /500 m": a piece of cardio's pace, or nil without a distance and a time.
    static func pace(_ set: SetInput, columns: SetColumns) -> String? {
        guard let metres = set.distanceM, let seconds = set.durationS else { return nil }
        return Piece(metres: metres, seconds: seconds, scale: columns.distanceScale ?? .long).paceText()
    }

    /// "Target 0:30–1:00 @ 7–8", "Target 40–60 yd", "Target 500 m": a hold's,
    /// carry's or piece's plan.
    static func target(_ measure: MeasureRange, columns: SetColumns, rpe: Bounds?) -> String? {
        var parts: [String] = []
        if let metres = measure.distanceM, let scale = columns.distanceScale {
            let low = decimalText(scale.value(ofMetres: metres.min))
            let high = scale.text(metres.max)
            parts.append(metres.min == metres.max ? high : "\(low)–\(high)")
        }
        if let seconds = measure.seconds {
            let high = timeText(seconds.max)
            parts.append(seconds.min == seconds.max ? high : "\(timeText(seconds.min))–\(high)")
        }
        guard !parts.isEmpty else { return nil }
        let effort = rpe.map { " \(Self.rpe($0))" } ?? ""
        return "Target \(parts.joined(separator: " in "))\(effort)"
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
