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
    }

    /// One line under Went well or Work on.
    struct Line: Equatable, Identifiable {
        enum Kind: Equatable {
            /// Weight goes up next time.
            case up
            /// Every planned set done, or the sets done today.
            case done
            /// A top set that beat last time's.
            case gain
            /// Short of the plan.
            case work
            /// Weight comes down next time.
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
        var meta: String
        var wentWell: [Line]
        var workOn: [Line]
        var goingUp: [WorkoutResult.NextTime]
        var holding: [WorkoutResult.NextTime]
        /// The week this workout filled; nil before it is read.
        var week: Week?

        init(_ result: WorkoutResult, week: FinishWeek? = nil) {
            let lifted = WorkoutSummaryText.moment(result)
            moment =
                lifted?.kind == .best ? lifted : week.flatMap { WorkoutSummaryText.milestone($0.lifetime) } ?? lifted
            meta = WorkoutSummaryText.meta(result, lifetime: week?.lifetime)
            self.week = week.map(WorkoutSummaryText.week)
            wentWell = WorkoutSummaryText.wentWell(result)
            workOn = WorkoutSummaryText.workOn(result)
            goingUp = WorkoutSummaryText.goingUp(result)
            holding = WorkoutSummaryText.holding(result)
        }
    }

    /// The most Went well shows, so it stays a glance.
    static let wellLimit = 3

    /// "2 new bests" with a line per best, or "1 more rep on Back Squat". Nil on a day with neither.
    static func moment(_ result: WorkoutResult) -> Moment? {
        if !result.bests.isEmpty {
            let count = result.bests.count
            let lines = result.bests.prefix(2).map(bestLine)
            return Moment(kind: .best, title: count == 1 ? "New best" : "\(count) new bests", lines: Array(lines))
        }
        guard let lead = result.lead else { return nil }
        return Moment(kind: .gain, title: gainTitle(lead), lines: [lead.text])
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

    /// Lifts going up, every planned set done, and gains on last time the
    /// moment didn't already name. Never empty: a day with none of them
    /// still counts its sets.
    static func wentWell(_ result: WorkoutResult) -> [Line] {
        var lines: [Line] = []
        let ups = result.nextTimes.filter { $0.decision == .addLoad }
        if let only = ups.first, ups.count == 1 {
            lines.append(Line(kind: .up, title: "\(only.name) goes up next time", detail: why(only)))
        } else if !ups.isEmpty {
            lines.append(
                Line(
                    kind: .up, title: "\(ups.count) lifts go up next time",
                    detail: ups.map(\.name).joined(separator: ", ")))
        }
        if let done = allPlannedDone(result.nextTimes) {
            lines.append(Line(kind: .done, title: "Every planned set done", detail: "\(done) of \(done)"))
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
        if lines.isEmpty {
            let sets = result.figures.workingSets
            lines.append(Line(kind: .done, title: sets == 1 ? "1 set done" : "\(sets) sets done"))
        }
        return Array(lines.prefix(wellLimit))
    }

    /// Each lift short of its plan with why, and each lift coming down with the rule's reason.
    static func workOn(_ result: WorkoutResult) -> [Line] {
        result.nextTimes.compactMap { next in
            switch next.decision {
            case .drop, .deload:
                let title =
                    next.loadLb.map { "\(next.name) drops to \(loadLabel($0))" } ?? "\(next.name) goes lighter"
                return Line(kind: .down, title: title, detail: next.because, exerciseID: next.exerciseID)
            case .hold, .addReps:
                guard short(next) else { return nil }
                return Line(kind: .work, title: next.name, detail: why(next), exerciseID: next.exerciseID)
            default:
                return nil
            }
        }
    }

    /// The lifts whose weight goes up next time, for the Next time list.
    static func goingUp(_ result: WorkoutResult) -> [WorkoutResult.NextTime] {
        result.nextTimes.filter { $0.decision == .addLoad }
    }

    /// Every lift repeating its weight next time, a lift short of its plan
    /// included: Work on says why, this says what to load. Drops name their
    /// weight under Work on already.
    static func holding(_ result: WorkoutResult) -> [WorkoutResult.NextTime] {
        result.nextTimes.filter { ![.addLoad, .drop, .deload].contains($0.decision) }
    }

    /// "1 lift stays the same", "3 lifts stay the same".
    static func sameLabel(_ count: Int) -> String {
        count == 1 ? "1 lift stays the same" : "\(count) lifts stay the same"
    }

    /// "58:12 · 15 sets · 5 lifts".
    static func meta(_ result: WorkoutResult) -> String {
        let sets = result.figures.workingSets
        let lifts = result.nextTimes.count
        return [
            FigureText.duration(result.figures.durationSeconds),
            sets == 1 ? "1 set" : "\(sets) sets",
            lifts == 1 ? "1 lift" : "\(lifts) lifts",
        ].joined(separator: " · ")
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
    private static func allPlannedDone(_ nextTimes: [WorkoutResult.NextTime]) -> Int? {
        let planned = nextTimes.filter { $0.plannedSets != nil }
        guard !planned.isEmpty else { return nil }
        let done = planned.map { next in next.sets.filter { $0.type.isWork }.count }
        guard zip(planned, done).allSatisfy({ $1 >= ($0.plannedSets ?? 0) }) else { return nil }
        return done.reduce(0, +)
    }

    /// "225 × 6, 5 lb more than last time."
    private static func setText(_ gain: VersusLastTime) -> String {
        let text = gain.text
        let prefix = "\(gain.name) "
        return text.hasPrefix(prefix) ? String(text.dropFirst(prefix.count)) : text
    }
}
