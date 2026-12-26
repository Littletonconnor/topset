import Contracts
import Foundation
import Training

/// What the coach looked at and found fine, in words.
extension CoachText {
    /// One thing looked at and found fine.
    public struct Fact: Hashable, Sendable, Identifiable {
        public var title: String
        public var detail: String
        public var id: String { title }
    }

    /// Everything beside the week's answer, each only when the log says it is
    /// fine. One about sleep, cardio or food gets the lifting in one row; one
    /// about a lift gets its effort and rest apart.
    public static func cleared(_ answer: CoachAnswer, in review: WeeklyCheckIn? = nil) -> [Fact] {
        let isWhole = [.losingWeight, .shortSleep, .moreCardio].contains(answer.kind)
        let lifting =
            isWhole ? [lifting(answer.cleared, in: review)].compactMap(\.self) : effortAndRest(answer.cleared)
        return lifting + habits(answer.cleared, review?.proof)
    }

    /// Everything that went as it should in a week to change nothing.
    public static func cleared(_ steady: CoachSteady, in review: WeeklyCheckIn) -> [Fact] {
        let up =
            steady.lifts == 1 ? String(localized: "1 lift went up") : String(localized: "\(steady.lifts) lifts went up")
        let lifting = Fact(title: String(localized: "Lifting"), detail: "\(workouts(review)), \(up)")
        return [lifting] + habits(steady.cleared, review.proof)
    }

    /// "4 of 4 workouts, 2 reps left on most sets"; nil when workouts were missed and no set was rated.
    private static func lifting(_ cleared: CoachAnswer.Cleared, in review: WeeklyCheckIn?) -> Fact? {
        let done = review.flatMap { $0.daysDone >= $0.daysPlanned ? workouts($0) : nil }
        let left = cleared.left.map(effort)
        let detail = [done, left].compactMap(\.self).joined(separator: ", ")
        return detail.isEmpty ? nil : Fact(title: String(localized: "Lifting"), detail: detail)
    }

    private static func workouts(_ review: WeeklyCheckIn) -> String {
        String(localized: "\(review.daysDone) of \(review.daysPlanned) workouts")
    }

    private static func effortAndRest(_ cleared: CoachAnswer.Cleared) -> [Fact] {
        var facts: [Fact] = []
        if let left = cleared.left {
            facts.append(Fact(title: String(localized: "Effort"), detail: effort(left)))
        }
        if let rest = cleared.restS {
            facts.append(
                Fact(
                    title: String(localized: "Rest"),
                    detail: String(localized: "About \(PlanText.rest(Int(rest))) between sets")))
        }
        return facts
    }

    private static func habits(_ cleared: CoachAnswer.Cleared, _ proof: WeekProof?) -> [Fact] {
        var facts: [Fact] = []
        if let minutes = cleared.sleepMin {
            facts.append(Fact(title: String(localized: "Sleep"), detail: slept(minutes, usual: proof?.sleep?.usual)))
        }
        if let proof, let cardio = proof.cardio, cleared.cardio != nil {
            facts.append(
                Fact(
                    title: proof.isRunning ? String(localized: "Runs") : String(localized: "Cardio"),
                    detail: steady(cardio, proof.measure)))
        }
        if let change = cleared.weightLbWeek {
            facts.append(Fact(title: String(localized: "Weight"), detail: weight(change)))
        }
        return facts
    }

    private static func effort(_ left: Double) -> String {
        switch Int(left) {
        case 1: String(localized: "1 rep left on most sets")
        default: String(localized: "\(Int(left)) reps left on most sets")
        }
    }

    private static func weight(_ change: Double) -> String {
        let size = BodyText.text(.bodyweightLb, abs(change))
        if change > 0 { return String(localized: "Up \(size) a week, enough to grow") }
        return change < 0
            ? String(localized: "Down \(size) a week, slow enough to hold muscle")
            : String(localized: "Your weight is holding steady")
    }

    /// Within 20 minutes is the usual, as on Today.
    private static func slept(_ minutes: Double, usual: Double?) -> String {
        let night = String(localized: "\(hours(minutes)) a night")
        guard let usual, abs(minutes - usual) < 20 else { return night }
        return String(localized: "\(night), your usual")
    }

    /// Within a sixth either way reads as no change.
    private static func steady(_ cardio: CoachCardio, _ measure: WeekProof.Measure) -> String {
        let week = String(localized: "\(amount(cardio.recent, measure)) a week")
        guard cardio.before > 0, abs(cardio.recent - cardio.before) * 6 <= cardio.before else { return week }
        return String(localized: "\(week), same as always")
    }
}
