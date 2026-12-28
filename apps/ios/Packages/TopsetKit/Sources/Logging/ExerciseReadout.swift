import Foundation
import Store
import Training

/// How an exercise reads mid-workout, in Topset's notation: the target on
/// the set ("Target 4–6 reps @ 8"), last time ("230 × 6 · 6 · 5 · 5"), and
/// the top set. Pure, so the page only lays out strings.
enum ExerciseReadout {
    /// "235 × 6", "– × 6" before a weight is typed.
    static func set(loadLb: Double?, reps: Int?, added: Bool = false) -> String {
        let count = reps.map(String.init) ?? "–"
        guard let loadLb, !added || loadLb > 0 else { return reps == 1 ? "1 rep" : "\(count) reps" }
        return added ? "+\(loadText(loadLb)) × \(count)" : "\(loadText(loadLb)) × \(count)"
    }

    /// "Target 4–6 reps @ 8", "Target 8–10 reps @ 7–8", or nil with no plan.
    static func target(reps: Bounds?, rpe: Bounds?, effort scale: EffortScale = .rpe) -> String? {
        guard let reps else {
            return rpe.map { "Target \(scale == .rpe ? String(scale.after($0).dropFirst()) : scale.range($0))" }
        }
        let range = range(reps)
        let effort = rpe.map(scale.after) ?? ""
        return "Target \(range) \(range == "1" ? "rep" : "reps")\(effort)"
    }

    /// What one set aims for: the max it comes from only while the set is at the weight the plan made of it.
    /// A set with reps of its own says those: "5 reps", or "5 or more" when it goes past them.
    static func aim(of set: WorkoutSet, effort: EffortScale?) -> String? {
        if let own = set.ownReps {
            let reps = range(own)
            if set.goesPastReps { return String(localized: "\(reps) or more") }
            return own.max == 1 ? String(localized: "1 rep") : String(localized: "\(reps) reps")
        }
        return set.exercise.flatMap { aim(of: $0, isAtTarget: set.loadLb == $0.targetLoadLb, effort: effort) }
    }

    /// What a set aims for, at the right of its card's title: "4–6, RPE 7–8",
    /// "4–6 reps, 2–3 left", "4–6 reps" for a lifter who never rates a set, "0:30–1:00, RPE 7–8", "Your max: 315", or nil with no plan.
    /// - Parameter isAtTarget: the set is at the lift's target weight, so it comes from the lifter's max.
    static func aim(of exercise: WorkoutExercise, isAtTarget: Bool = true, effort: EffortScale?) -> String? {
        if isAtTarget, exercise.percent != nil, let max = exercise.maxLb { return MaxText.yours(max) }
        let how = effort.flatMap { exercise.rpeRange.map($0.range) }
        let count = exercise.repRange.map { reps in
            effort == .rpe && how != nil ? range(reps) : "\(range(reps)) \(reps.max == 1 ? "rep" : "reps")"
        }
        let what = exercise.measure.flatMap { measured($0, columns: exercise.columns) } ?? count
        let parts = [what, how].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }

    /// For a set planned by effort rather than weight: what the RPE means.
    /// RPE 7–8 → "Pick a weight that leaves 2–3 reps".
    static func effortHint(rpe: Bounds) -> String {
        let most = RPE.repsInReserve(rpe.min)
        let fewest = RPE.repsInReserve(rpe.max)
        if most <= 0 { return "Go until you can't do another rep" }
        let reps =
            fewest == most ? decimalText(most) : "\(decimalText(max(0, fewest)))–\(decimalText(most))"
        let word = reps == "1" ? "rep" : "reps"
        return "Pick a weight that leaves \(reps) \(word)"
    }

    /// "230 × 6 · 6 · 5 · 5" when the weight held, else "230 × 6 · 225 × 5".
    static func line(_ sets: [SetInput], added: Bool = false) -> String? {
        let working = sets.filter { $0.type.isWork && $0.reps != nil }
        guard let first = working.first else { return nil }
        var parts = [set(loadLb: first.loadLb, reps: first.reps, added: added)]
        for (previous, current) in zip(working, working.dropFirst()) {
            let sameLoad = previous.loadLb == current.loadLb
            let reps = current.reps.map(String.init) ?? "–"
            parts.append(sameLoad ? reps : set(loadLb: current.loadLb, reps: current.reps, added: added))
        }
        return parts.joined(separator: " · ")
    }

    /// Last time in the lift's own columns: a lift in reps reads as `line`
    /// does; a hold "0:45 · 0:40", a carry "70 × 40 yd · 70 × 40 yd", one
    /// rower piece "500 m in 1:58 · 1:58 /500 m".
    static func line(_ sets: [SetInput], columns: SetColumns) -> String? {
        if columns.columns.contains(.reps), !columns.columns.contains(.load(.assist)) {
            return line(sets, added: columns.columns.contains(.load(.added)))
        }
        let working = sets.filter { $0.type.isWork && columns.isComplete($0, needsWeight: false) }
        guard !working.isEmpty else { return nil }
        var parts = working.map { columns.figure(of: $0) }
        if columns.isCardio, working.count == 1, let pace = pace(working[0], columns: columns) { parts.append(pace) }
        return parts.joined(separator: " · ")
    }

    /// "1:58 /500 m": a piece of cardio's pace, or nil without a distance and a time.
    static func pace(_ set: SetInput, columns: SetColumns) -> String? {
        guard let metres = set.distanceM, let seconds = set.durationS else { return nil }
        return Piece(metres: metres, seconds: seconds, scale: columns.distanceScale ?? .long).paceText()
    }

    /// "Target 0:30–1:00 @ 7–8", "Target 40–60 yd", "Target 500 m": a hold's,
    /// carry's or piece's plan.
    static func target(_ measure: MeasureRange, columns: SetColumns, rpe: Bounds?, effort scale: EffortScale = .rpe)
        -> String?
    {
        let effort = rpe.map(scale.after) ?? ""
        return measured(measure, columns: columns).map { "Target \($0)\(effort)" }
    }

    /// "0:30–1:00", "40–60 yd", "500 m in 1:58".
    private static func measured(_ measure: MeasureRange, columns: SetColumns) -> String? {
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
        return parts.isEmpty ? nil : parts.joined(separator: " in ")
    }

    /// The heaviest set, then the most reps at that weight.
    static func top(_ sets: [SetInput]) -> SetInput? {
        sets.filter { $0.type.isWork && ($0.loadLb ?? 0) > 0 && ($0.reps ?? 0) > 0 }.max { lhs, rhs in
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
}
