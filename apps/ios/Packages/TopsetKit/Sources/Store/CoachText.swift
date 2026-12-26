import Contracts
import Foundation
import Training

/// The coach's answer in words: what is wrong, the numbers that show it, and
/// the fix with its button. Today's row and the answer's own page read from
/// here, so they always say the same thing.
public enum CoachText {
    /// "Your chest needs more sets".
    public static func title(_ answer: CoachAnswer) -> String {
        let lift = lift(answer)
        switch answer.kind {
        case .limit: return String(localized: "Swap \(lift)")
        case .missed: return String(localized: "Nothing trains your \(muscle(answer))")
        case .gap: return gap(answer.job).title
        case .losingWeight: return String(localized: "Eat more this week")
        case .stoppingEarly: return String(localized: "You’re stopping too early")
        case .shortRest: return String(localized: "Rest longer on \(lift)")
        case .shortSleep: return String(localized: "Sleep more this week")
        case .moreCardio: return String(localized: "Do fewer leg sets this week")
        case .tired: return String(localized: "Take a lighter week")
        case .moreSets:
            return isPlural(muscle(answer))
                ? String(localized: "Your \(muscle(answer)) need more sets")
                : String(localized: "Your \(muscle(answer)) needs more sets")
        case .newLift: return String(localized: "Time to swap \(lift)")
        }
    }

    /// The first fact, for Today's row: "Bench Press stuck 3 weeks".
    public static func detail(_ answer: CoachAnswer) -> String {
        switch answer.kind {
        case .limit: return String(localized: "Your limit: \(answer.area ?? "")")
        case .missed:
            return isPlural(muscle(answer))
                ? String(localized: "You want to bring them up") : String(localized: "You want to bring it up")
        case .gap: return gap(answer.job).detail
        case .losingWeight: return lost(answer)
        case .tired: return String(localized: "The same weights feel harder")
        case .shortSleep:
            return answer.exerciseId == nil
                ? String(localized: "\(hours(answer.from ?? 0)) a night")
                : String(localized: "\(lift(answer)) is stuck")
        case .moreCardio: return String(localized: "\(lift(answer)) is stuck")
        case .shortRest: return String(localized: "You take about \(PlanText.rest(Int(answer.from ?? 0)))")
        case .stoppingEarly, .moreSets, .newLift:
            return String(localized: "\(lift(answer)) stuck \(answer.weeks ?? 0) weeks")
        }
    }

    /// The problem and its proof, under the page's title.
    /// - Parameter proof: the nights and cardio an answer about them is read from.
    public static func lead(_ answer: CoachAnswer, proof: WeekProof? = nil, effort: EffortScale = .current) -> String {
        switch answer.kind {
        case .limit:
            return String(
                localized: "You asked to work around “\(answer.area ?? "")”, and \(lift(answer)) puts load right on it."
            )
        case .missed:
            return isPlural(muscle(answer))
                ? String(localized: "You want to bring them up, and other lifts only work them a little.")
                : String(localized: "You want to bring it up, and other lifts only work it a little.")
        case .gap: return gap(answer.job).lead
        case .losingWeight:
            return String(
                localized: "\(lost(answer)), and muscle is hard to build while your weight drops.")
        case .shortSleep: return shortSleep(answer, proof)
        case .moreCardio: return moreCardio(answer, proof)
        case .stoppingEarly:
            return String(
                localized:
                    "Most of your \(muscle(answer)) sets end with 4 or more reps left. Going closer to your limit builds more muscle."
            )
        case .shortRest:
            return String(
                localized:
                    "\(stuck(answer)) You rest about \(PlanText.rest(Int(answer.from ?? 0))), and the next set pays for it in reps."
            )
        case .tired: return harder(by: Int(answer.from ?? 1), effort: effort)
        case .moreSets: return stuck(answer)
        case .newLift:
            return String(
                localized:
                    "\(stuck(answer)) Your effort and sets are there, so give the muscle a new lift to get strong on.")
        }
    }

    /// "The same weights felt about 1 RPE harder…", or how many fewer reps a first-year lifter has left.
    public static func harder(by count: Int, effort: EffortScale = .current) -> String {
        guard effort == .repsLeft else {
            return String(
                localized:
                    "The same weights felt about \(count) RPE harder across your lifts. A lighter week now lets fatigue clear."
            )
        }
        return String(
            localized: "You finish sets with about \(count) fewer left. A lighter week now lets fatigue clear.")
    }

    /// "Barbell Bench Press hasn’t beaten 195 × 6 in 3 weeks."
    private static func stuck(_ answer: CoachAnswer) -> String {
        String(localized: "\(lift(answer)) hasn’t beaten \(set(answer.set)) in \(answer.weeks ?? 0) weeks.")
    }

    /// "Down 4 lb in 4 weeks".
    private static func lost(_ answer: CoachAnswer) -> String {
        BodyText.change(.bodyweightLb, (answer.from ?? 0) * Double(BodyTrend.changeDays / 7))
    }

    /// "195 × 6" in the lifter's unit; "× 12" for a lift with no weight added.
    public static func set(_ set: GoalSet?) -> String {
        guard let set else { return "" }
        return HouseText.set(loadLb: set.loadLb > 0 ? set.loadLb : nil, reps: set.reps, rpe: nil)
    }

    static func lift(_ answer: CoachAnswer) -> String { answer.exerciseId.map(Catalog.name) ?? "" }

    /// "chest", "side delts".
    static func muscle(_ answer: CoachAnswer) -> String {
        if let job = answer.job { return gap(job).muscle }
        if let muscle = answer.muscle { return muscle.rawValue.replacing("_", with: " ") }
        return answer.group.map { PlanReview.name($0).lowercased() } ?? ""
    }

    /// The page's small title once it scrolls: "Your chest", or the whole title for an answer about no one muscle.
    public static func subject(_ answer: CoachAnswer) -> String {
        if [.losingWeight, .shortSleep, .moreCardio].contains(answer.kind) { return String(localized: "This week") }
        let name = muscle(answer)
        return name.isEmpty ? title(answer) : String(localized: "Your \(name)")
    }

    /// "Quads need", "chest needs".
    private static func isPlural(_ muscle: String) -> Bool { muscle.hasSuffix("s") }
}
