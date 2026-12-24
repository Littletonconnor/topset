import Contracts
import Foundation
import Store
import Training

/// The check-in's words, in the lifter's unit: each goal's status and line,
/// and each highlight's title, reason and next step. Written once when the
/// screen builds, never in `body`.
enum CheckInText {
    /// "260 × 5" in the lifter's unit.
    static func set(_ set: GoalSet) -> String {
        HouseText.set(loadLb: set.loadLb, reps: set.reps, rpe: nil)
    }

    /// "On pace", "Ahead", "Behind", "Flat", "Reached".
    static func status(_ status: GoalStatus) -> String {
        switch status {
        case .reached: String(localized: "Reached")
        case .ahead: String(localized: "Ahead")
        case .onPace: String(localized: "On pace")
        case .behind: String(localized: "Behind")
        case .flat: String(localized: "Flat")
        }
    }

    /// "250 × 5 now · goal 260 × 5".
    static func goalLine(_ line: WeeklyCheckIn.GoalLine) -> String {
        guard let progress = line.progress else {
            return String(localized: "Goal \(set(line.goal)) · log a set to start")
        }
        return String(localized: "\(set(progress.now)) now · goal \(set(line.goal))")
    }

    /// "10 lb to go · next week 255 × 5", "Reached with 2 weeks left".
    static func goalFoot(_ line: WeeklyCheckIn.GoalLine, weeksLeft: Int) -> String? {
        guard let progress = line.progress else { return nil }
        if progress.status == .reached {
            return weeksLeft > 0
                ? String(localized: "Reached with \(weeksLeft) weeks left") : String(localized: "Reached")
        }
        let toGo = String(localized: "\(loadLabel(progress.toGoLb)) to go")
        guard let next = line.next else { return toGo }
        return String(localized: "\(toGo) · next time \(set(next))")
    }

    /// The highlight's title, the reason under it, and its button, if it has one.
    static func highlight(_ item: CheckInHighlight) -> (title: String, detail: String, button: String?) {
        let lift = item.exerciseId.map(Catalog.name) ?? ""
        let group = item.group.map(PlanReview.name) ?? ""
        let shown = item.set.map(set) ?? ""
        let from = Int(item.from ?? 0)
        let count = item.count ?? 0
        switch item.kind {
        case .goalBehind:
            return (
                count == 1
                    ? String(localized: "\(lift) a week behind") : String(localized: "\(lift) \(count) weeks behind"),
                String(localized: "Goal \(shown). Behind on two check-ins in a row."),
                String(localized: "What would help")
            )
        case .muscleAdd:
            return (
                String(localized: "\(group) flat for 2 weeks"),
                String(localized: "Its lifts held on \(from) sets a week. 2 more sets give them a reason to climb."),
                String(localized: "Add 2 sets")
            )
        case .ratingsHarder:
            return (
                String(localized: "Same weights felt harder"),
                harder(by: count),
                item.action == .lighterWeek ? String(localized: "Next week lighter") : nil
            )
        case .muscleRemove:
            return (
                String(localized: "\(group): ratings climbing"),
                String(
                    localized:
                        "Its lifts held on \(from) sets while the same weights felt harder. 2 fewer sets help it recover."
                ),
                String(localized: "Drop 2 sets")
            )
        case .stalled:
            return (
                String(localized: "\(lift) stalled"),
                String(localized: "Next time \(shown)."), nil
            )
        case .shortWeek:
            return item.action == .addWeek
                ? (
                    String(localized: "Second short week"),
                    String(localized: "One more week finishes the block as planned."), String(localized: "Add a week")
                )
                : (
                    String(localized: "\(count) days this week"),
                    String(localized: "Next week runs as planned."), nil
                )
        case .record:
            return (String(localized: "\(lift) \(shown)"), String(localized: "Your best yet."), nil)
        case .goalReachedEarly:
            return (
                String(localized: "\(lift) hit \(shown)"),
                String(localized: "With weeks to spare."),
                item.action == .raiseGoal ? String(localized: "Raise the goal") : nil
            )
        }
    }

    /// "About 1 RPE harder across your lifts…", or how many fewer reps a first-year lifter has left.
    static func harder(by count: Int, effort: EffortScale = .current) -> String {
        guard effort == .repsLeft else {
            return String(
                localized: "About \(count) RPE harder across your lifts. A lighter week now lets fatigue clear.")
        }
        return String(
            localized: "You finish sets with about \(count) fewer left. A lighter week now lets fatigue clear.")
    }

    /// "+1", "−1" or "Steady": same weights rated against before.
    static func ratings(_ shift: Double?) -> String {
        guard let shift else { return "–" }
        let rounded = Int(abs(shift).rounded())
        if rounded == 0 { return String(localized: "Steady") }
        return shift > 0 ? "+\(rounded)" : "−\(rounded)"
    }

    /// "Needs about 3 lb a week · this lift climbs 2 lb a week".
    static func pace(needed: Double?, own: Double?) -> String? {
        guard let needed else { return nil }
        let need = String(localized: "Needs \(loadLabel(max(0, needed), whole: true)) a week")
        guard let own else { return need }
        return String(localized: "\(need) · this lift climbs \(loadLabel(max(0, own), whole: true)) a week")
    }
}
