import Store
import Training

/// Why each lift's weight held, rose or dropped, and what moves it next, in
/// the words a coach would use. Read from today's sets against the lift's
/// plan; a case the plan can't explain keeps the progression rule's own reason.
extension WorkoutSummaryText {
    /// How next time's weight compares with today's.
    enum Change: Equatable {
        case same
        case up(String)
        case down(String)
    }

    /// A labelled line under the target: "To add weight", "All 4 sets at 6 reps, RPE 8 or easier."
    struct Goal: Equatable {
        var label: String
        var text: String
    }

    /// Same, up or down by how much, against the heaviest working set today.
    /// Nil for a lift with no weight, assisted lifts and timed or distance work.
    static func change(_ next: WorkoutResult.NextTime) -> Change? {
        guard next.measure == nil, !assisted(next), !bodyweightOnly(next), let load = next.loadLb else { return nil }
        guard let today = judged(next).compactMap(\.loadLb).max() else { return nil }
        let diff = climbed(next) ?? load - today
        guard loadText(abs(diff)) != "0" else { return .same }
        return diff > 0 ? .up(loadLabel(diff)) : .down(loadLabel(-diff))
    }

    /// Today against the plan: "3 of 4 sets done.", "All 3 sets at 7, under the 8–10 range."
    static func why(_ next: WorkoutResult.NextTime, effort scale: EffortScale = .rpe) -> String {
        let because = scale.reworded(next.because)
        if next.isPercent || next.climb != Climb() { return climbingWhy(next) ?? because }
        // Held by the rule, yet heavier than today: the first workout after a
        // deload, which only the rule's own line explains.
        if next.decision == .hold, case .up = change(next) { return because }
        let sets = judged(next)
        let moves: [NextTargetResult.Decision] = [.hold, .addReps, .addLoad]
        guard next.measure == nil, !assisted(next), let range = next.reps, moves.contains(next.decision),
            !sets.isEmpty
        else { return because }
        let reps = sets.map { Int($0.reps ?? 0) }
        let (low, high) = (Int(range.min), Int(range.max))
        let span = low == high ? "\(low) reps" : "the \(low)–\(high) range"
        if next.decision == .addLoad {
            guard reps.allSatisfy({ $0 >= high }) else { return because }
            let top = low == high ? "\(high) reps" : "the top of \(low)–\(high)"
            let effort =
                next.rpe.map { scale == .rpe ? ", at \(scale.atMost($0.max))" : ", with \(scale.atMost($0.max))" } ?? ""
            return described(reps, "\(top)\(effort)")
        }
        if let planned = next.plannedSets, sets.count < planned { return "\(sets.count) of \(planned) sets done." }
        let under = reps.filter { $0 < low }.count
        if under == reps.count { return described(reps, "under \(span)") }
        if under > 0 { return "\(repList(reps)): \(under) of \(reps.count) sets under \(span)." }
        if reps.allSatisfy({ $0 >= high }) { return because }
        return described(reps, low == high ? "short of \(span)" : "inside \(low)–\(high)")
    }

    /// What earns the next jump, or what comes after one: "To add weight",
    /// "All 4 sets at 6 reps, RPE 8 or easier." Nil when there's nothing to add.
    static func goal(_ next: WorkoutResult.NextTime, effort scale: EffortScale = .rpe) -> Goal? {
        if next.climb != Climb() { return climbingGoal(next, effort: scale) }
        return plainGoal(next, effort: scale)
    }

    /// The goal of a lift whose sets move together.
    private static func plainGoal(_ next: WorkoutResult.NextTime, effort scale: EffortScale) -> Goal? {
        guard next.measure == nil, !next.isPercent, !assisted(next), let range = next.reps, (next.loadLb ?? 0) > 0
        else { return nil }
        // A new lifter's barbell lift adds weight at the bottom of its range.
        let high = Int(next.linear ? range.min : range.max)
        switch next.decision {
        case .hold, .addReps:
            if case .up = change(next) { return nil }
            let sets = judged(next)
            let full = sets.count >= (next.plannedSets ?? sets.count)
            let effort = next.rpe.map { ", \(scale.atMost($0.max))" } ?? ""
            if full, !sets.isEmpty, sets.allSatisfy({ Int($0.reps ?? 0) >= high }) {
                guard let rpe = next.rpe else { return nil }
                return Goal(
                    label: "To add weight",
                    text: "The same reps \(scale == .rpe ? "at" : "with") \(scale.atMost(rpe.max)).")
            }
            let count = next.plannedSets ?? sets.count
            return Goal(label: "To add weight", text: "\(everySet(count)) at \(high) reps\(effort).")
        case .addLoad:
            return Goal(
                label: "Then",
                text: next.linear
                    ? "\(high) reps on every set adds weight again." : "Build back up to \(high) reps on every set.")
        case .drop:
            return Goal(label: "Then", text: "Rebuild to \(high) reps on every set, then add weight.")
        default:
            return nil
        }
    }

    /// The weight-finding line for this lift; none for a bodyweight lift, which moves by reps.
    static func calibrationLine(for next: WorkoutResult.NextTime) -> String? {
        bodyweightOnly(next) ? nil : calibrationLine(next.calibration)
    }

    /// What a lift still being learnt means for its weight.
    static func calibrationLine(_ state: CalibrationState) -> String? {
        switch state {
        case .finding: "Finding its weight. It moves in bigger steps for now; rating each set settles it sooner."
        case .settling: "Settling in. A workout or two more of rated sets and it moves in smaller steps."
        case .calibrated: nil
        }
    }

    /// The sets the rule judges: working sets with reps.
    static func judged(_ next: WorkoutResult.NextTime) -> [SetInput] {
        next.sets.filter { ($0.type == .working || $0.type == .failure) && $0.reps != nil }
    }

    static func assisted(_ next: WorkoutResult.NextTime) -> Bool {
        next.columns?.columns.contains(.load(.assist)) ?? false
    }

    /// "All 3 sets at 7, under the 8–10 range." or "9, 9, 8, inside 8–10."
    private static func described(_ reps: [Int], _ tail: String) -> String {
        guard let first = reps.first, reps.count > 1, reps.allSatisfy({ $0 == first }) else {
            return reps.count == 1 ? "Your set at \(reps[0]), \(tail)." : "\(repList(reps)), \(tail)."
        }
        return "\(everySet(reps.count)) at \(first), \(tail)."
    }

    static func everySet(_ count: Int) -> String {
        switch count {
        case 1: "Your set"
        case 2: "Both sets"
        default: "All \(count) sets"
        }
    }

    private static func repList(_ reps: [Int]) -> String {
        reps.map(String.init).joined(separator: ", ")
    }
}
