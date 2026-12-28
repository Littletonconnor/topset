import Store
import Training

/// The light summary: one moment worth celebrating, what went well, and what
/// to work on. Read from the same results as each lift's row, so a lift's
/// sheet always agrees with the line that opened it.
extension WorkoutSummaryText {
    /// The workout's one big moment: new bests, or else the biggest gain on last time.
    struct Moment: Equatable {
        enum Kind: Equatable {
            case best
            case gain
            /// A lifetime workout count: 10, 25, 50, 100 and on.
            case milestone
        }

        var kind: Kind
        var title: String
        var lines: [String]
        var picture: Picture?

        /// What it is drawn as.
        enum Picture: Equatable {
            /// The bar a best was lifted on, or the lifter doing it for a lift with none.
            case bar(exerciseID: String, loadLb: Double?)
            case lift(exerciseID: String)
            /// The count, cast on a plate.
            case plate(Int)
        }
    }

    /// One line under Went well or Work on.
    struct Line: Equatable, Identifiable {
        enum Kind: Equatable {
            /// Every planned set done.
            case done
            /// A top set that beat last time's.
            case gain
            /// Short of the plan.
            case work
            /// Coming down next time, with why.
            case down
        }

        var kind: Kind
        var title: String
        var detail: String?
        /// The lift whose sheet the line opens; nil for a line about the whole workout.
        var exerciseID: String?
        var id: String { "\(kind)-\(exerciseID ?? title)" }
    }

    /// Everything the light summary shows, worked out once when the screen
    /// opens so the view only lays it out.
    struct Summary: Equatable {
        var moment: Moment?
        /// The first workout after weeks away, in place of a gain on last time.
        var back: Back?
        var meta: String
        var wentWell: [Line]
        var workOn: [Line]
        var next: NextTimes
        /// The week this workout filled; nil before it is read.
        var week: Week?

        init(_ result: WorkoutResult, week: FinishWeek? = nil, effort: EffortScale = .rpe) {
            let lifted = WorkoutSummaryText.moment(result)
            let back = WorkoutSummaryText.back(result)
            self.back = back
            let gain = back == nil ? lifted : nil
            moment =
                lifted?.kind == .best ? lifted : week.flatMap { WorkoutSummaryText.milestone($0.lifetime) } ?? gain
            meta = WorkoutSummaryText.meta(result, lifetime: week?.lifetime)
            self.week = week.map(WorkoutSummaryText.week)
            wentWell = WorkoutSummaryText.wentWell(result)
            workOn = WorkoutSummaryText.workOn(result, effort: effort)
            next = NextTimes(result)
        }
    }

    /// The most Went well shows, so it stays a glance.
    static let wellLimit = 3

    /// "2 new bests" with a line per best, or "1 more rep on Back Squat". Nil on a day with neither.
    static func moment(_ result: WorkoutResult) -> Moment? {
        if !result.bests.isEmpty {
            let count = result.bests.count
            let lines = result.bests.prefix(2).map(bestLine)
            let picture = result.bests.first.map {
                Moment.Picture.bar(exerciseID: $0.exerciseID, loadLb: $0.best.set.loadLb)
            }
            return Moment(
                kind: .best, title: count == 1 ? "New best" : "\(count) new bests", lines: Array(lines),
                picture: picture)
        }
        guard let lead = result.lead else { return nil }
        let lift = result.nextTimes.first { $0.versusLastTime == lead }?.exerciseID
        return Moment(
            kind: .gain, title: gainTitle(lead), lines: [lead.text], picture: lift.map { .lift(exerciseID: $0) })
    }

    /// "Barbell Bench Press, est. max up 7 lb." or "…, est. max 247 lb." on a first best.
    private static func bestLine(_ best: WorkoutResult.Best) -> String {
        let max = best.best.e1rmLb
        if let previous = best.previousLb, loadText(max - previous, whole: true) != "0" {
            return "\(best.name), est. max up \(loadLabel(max - previous, whole: true))."
        }
        return "\(best.name), est. max \(loadLabel(max, whole: true))."
    }

    /// "1 more rep on Back Squat", "10 lb more on Back Squat".
    private static func gainTitle(_ lead: VersusLastTime) -> String {
        switch lead.gain {
        case .heavier(let byLb): "\(loadLabel(byLb)) more on \(lead.name)"
        case .moreReps(let reps): "\(reps == 1 ? "1 more rep" : "\(reps) more reps") on \(lead.name)"
        }
    }

    /// What today showed: every planned set done, and gains on last time the
    /// moment didn't already name. Next time's weights have their own section.
    /// Empty on a day with neither: the sets are counted under the title already.
    static func wentWell(_ result: WorkoutResult) -> [Line] {
        var lines: [Line] = []
        if result.skippedLifts == 0, allPlannedDone(result.nextTimes) {
            lines.append(Line(kind: .done, title: "Every planned set done"))
        }
        let named = result.bests.isEmpty ? result.lead?.name : nil
        let gains = result.nextTimes.compactMap(\.versusLastTime).filter { $0.name != named }
            .filter { gain in !result.bests.contains { $0.name == gain.name } }
        if let only = gains.first, gains.count == 1 {
            lines.append(Line(kind: .gain, title: "Beat last time on \(only.name)", detail: setText(only)))
        } else if !gains.isEmpty {
            lines.append(
                Line(
                    kind: .gain, title: "\(gains.count) lifts beat last time",
                    detail: gains.map(\.name).joined(separator: ", ")))
        }
        return Array(lines.prefix(wellLimit))
    }

    /// Each lift short of its plan with why, and each lift coming down with
    /// the rule's reason; Next time gives the weights. A lighter session is
    /// short on purpose, so it leaves nothing to work on.
    static func workOn(_ result: WorkoutResult, effort: EffortScale = .rpe) -> [Line] {
        guard !result.deload else { return [] }
        return result.nextTimes.compactMap { next in
            switch next.decision {
            case .drop, .deload:
                return Line(
                    kind: .down, title: next.name, detail: effort.reworded(next.because), exerciseID: next.exerciseID)
            case .hold, .addReps:
                guard short(next) else { return nil }
                return Line(
                    kind: .work, title: next.name, detail: why(next, effort: effort), exerciseID: next.exerciseID)
            default:
                return nil
            }
        }
    }

    /// Every lift's next weight, in one place: up, down, then the ones that
    /// repeat. Sorted by how the weight moves from today's, so a lift that a
    /// deload made lighter reads as going back up, never as staying the same. A
    /// lift only warmed up for is left out, as it is from the lift count.
    struct NextTimes: Equatable {
        var up: [WorkoutResult.NextTime] = []
        var down: [WorkoutResult.NextTime] = []
        var same: [WorkoutResult.NextTime] = []
        /// "5 lifts go back up after the deload"; nil after any other workout.
        var note: String?

        init(_ result: WorkoutResult) {
            for next in result.nextTimes where WorkoutSummaryText.trained(next) {
                switch (next.decision, WorkoutSummaryText.change(next)) {
                case (.addLoad, _), (.hold, .up), (.addReps, .up): up.append(next)
                case (.drop, _), (.deload, _), (_, .down): down.append(next)
                default: same.append(next)
                }
            }
            guard result.deload, !up.isEmpty else { return }
            note =
                up.count == 1 ? "1 lift goes back up after the deload" : "\(up.count) lifts go back up after the deload"
        }

        /// The lifts whose weight moves, each with a row of its own.
        var moving: [WorkoutResult.NextTime] { up + down }
        var isEmpty: Bool { moving.isEmpty && same.isEmpty }
        /// Whether the lifts that stay the same fold behind one row: a single one is as short as its row.
        var foldsSame: Bool { same.count > 1 }
    }

    /// "1 lift stays the same", "3 lifts stay the same".
    static func sameLabel(_ count: Int) -> String {
        count == 1 ? "1 lift stays the same" : "\(count) lifts stay the same"
    }

    /// "58:12 · 15 sets · 5 lifts".
    static func meta(_ result: WorkoutResult) -> String {
        let sets = result.figures.workingSets
        return [
            FigureText.duration(result.figures.durationSeconds),
            sets == 1 ? "1 set" : "\(sets) sets",
            liftCount(result),
        ].joined(separator: " · ")
    }

    /// "1 lift", "5 lifts": those with a working set. One only warmed up
    /// for adds no sets to the line, so it adds no lift either.
    static func liftCount(_ result: WorkoutResult) -> String {
        let lifts = result.nextTimes.count(where: trained)
        return lifts == 1 ? "1 lift" : "\(lifts) lifts"
    }

    /// Whether the lift had a working set, rather than only a warm-up.
    static func trained(_ next: WorkoutResult.NextTime) -> Bool {
        next.sets.contains { $0.type.isWork }
    }

    /// Fewer sets than planned, or a set under the low end of its reps.
    static func short(_ next: WorkoutResult.NextTime) -> Bool {
        guard next.measure == nil, let range = next.reps else { return false }
        let sets = next.sets.filter { ($0.type == .working || $0.type == .failure) && $0.reps != nil }
        guard !sets.isEmpty else { return false }
        if let planned = next.plannedSets, sets.count < planned { return true }
        return sets.contains { Double($0.reps ?? 0) < range.min }
    }

    /// The working sets counted, when every lift with a plan got all of its sets.
    private static func allPlannedDone(_ nextTimes: [WorkoutResult.NextTime]) -> Bool {
        let planned = nextTimes.filter { $0.plannedSets != nil }
        return !planned.isEmpty
            && planned.allSatisfy { next in next.sets.filter { $0.type.isWork }.count >= (next.plannedSets ?? 0) }
    }

    /// "225 × 6, 5 lb more than last time."
    private static func setText(_ gain: VersusLastTime) -> String {
        let text = gain.text
        let prefix = "\(gain.name) "
        return text.hasPrefix(prefix) ? String(text.dropFirst(prefix.count)) : text
    }
}
