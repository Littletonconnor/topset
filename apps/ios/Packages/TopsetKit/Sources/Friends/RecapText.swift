import Contracts
import Foundation
import Store
import Training

/// Every line a month's or year's recap writes, kept apart from the views so each
/// wording is tested. Each lifter is compared with their own month before
/// and their own plan, never with someone else's weights.
enum RecapText {
    /// "November".
    static func monthName(_ month: Date) -> String {
        month.formatted(.dateTime.month(.wide))
    }

    /// "November", or "2026" for a year.
    static func name(_ period: RecapPeriod) -> String {
        switch period {
        case .month(let start): monthName(start)
        case .year(let start): start.formatted(.dateTime.year())
        }
    }

    /// What is cast on its plate: "2026", "NOV".
    static func cast(_ period: RecapPeriod) -> String {
        switch period {
        case .month(let start): start.formatted(.dateTime.month(.abbreviated)).uppercased()
        case .year: name(period)
        }
    }

    /// The stacks for a recap's weeks or months: "Nov 2" for a week, "N" for a month.
    static func stacks(_ recap: TrainingRecap) -> [RecapStacks.Stack] {
        recap.parts.map { part in
            let label =
                switch recap.period {
                case .month: part.start.formatted(.dateTime.month(.abbreviated).day())
                case .year: part.start.formatted(.dateTime.month(.narrow))
                }
            return RecapStacks.Stack(label: label, days: part.days)
        }
    }

    /// What VoiceOver reads for the stacks: "Days trained each week: Nov 1, 1. Nov 2, 3."
    static func stacksSpoken(_ recap: TrainingRecap) -> String {
        let each =
            switch recap.period {
            case .month: "Days trained each week"
            case .year: "Days trained each month"
            }
        let parts = recap.parts.map { part in
            let label =
                switch recap.period {
                case .month: part.start.formatted(.dateTime.month(.abbreviated).day())
                case .year: monthName(part.start)
                }
            return "\(label), \(part.days)"
        }
        return "\(each): \(parts.joined(separator: ". "))"
    }

    /// "12 days" or "1 day".
    static func days(_ count: Int) -> String {
        count == 1 ? "1 day" : "\(count) days"
    }

    /// "3 more than October", "2 fewer than October", "Same as October"; nil
    /// when the month or year before had none.
    static func versus(_ recap: TrainingRecap, calendar: Calendar = .iso) -> String? {
        guard recap.daysBefore > 0 else { return nil }
        let start = recap.period.previousStart(calendar: calendar)
        let name =
            switch recap.period {
            case .month: Self.name(.month(start))
            case .year: Self.name(.year(start))
            }
        let change = recap.days - recap.daysBefore
        if change == 0 { return "Same as \(name)" }
        return change > 0 ? "\(change) more than \(name)" : "\(-change) fewer than \(name)"
    }

    /// "14 workouts · 212 sets · 3 new bests", "141 workouts · 2,204 sets".
    static func figures(_ recap: TrainingRecap) -> String {
        let workouts = recap.workouts == 1 ? "1 workout" : "\(recap.workouts) workouts"
        let sets = recap.sets == 1 ? "1 set" : "\(recap.sets.formatted()) sets"
        let bests: String? =
            switch recap.newBests {
            case 0: nil
            case 1: "1 new best"
            default: "\(recap.newBests) new bests"
            }
        return [workouts, sets, bests].compactMap { $0 }.joined(separator: " · ")
    }

    /// "Est. max 225 → 235 lb".
    static func moved(_ lift: TrainingRecap.Lift, unit: WeightUnit = .current) -> String {
        "Est. max \(loadText(lift.fromLb, unit: unit, whole: true)) → \(loadLabel(lift.toLb, unit: unit, whole: true))"
    }

    /// The award's name: "Most consistent".
    static func award(_ kind: FriendsMonthRecord.AwardKind) -> String {
        switch kind {
        case .consistent: "Most consistent"
        case .strength: "Most strength gained"
        case .bests: "Most new bests"
        }
    }

    static func symbol(_ kind: FriendsMonthRecord.AwardKind) -> String {
        switch kind {
        case .consistent: "calendar"
        case .strength: "chart.line.uptrend.xyaxis"
        case .bests: "star"
        }
    }

    /// Everyone who won it.
    static func won(_ kind: FriendsMonthRecord.AwardKind, in month: FriendsMonthRecord) -> [FriendsMonthRecord.Person] {
        let ids = month.awards.filter { $0.kind == kind }.map(\.athleteID)
        return month.people.filter { ids.contains($0.athleteID) }
    }

    /// Who won, first names joined: "Ben", "Ana and Ben", "You and Ben".
    static func winners(_ kind: FriendsMonthRecord.AwardKind, in month: FriendsMonthRecord) -> String? {
        let names = won(kind, in: month).map {
            $0.me ? "You" : FriendsText.firstName($0.displayName)
        }
        return names.isEmpty ? nil : names.formatted(.list(type: .and))
    }

    /// The figure that won it, for the winner shown first: "12 of 12 days", "Back Squat +14 lb", "5 new bests".
    static func winningFigure(_ kind: FriendsMonthRecord.AwardKind, in month: FriendsMonthRecord) -> String? {
        let id = month.awards.first { $0.kind == kind }?.athleteID
        guard let person = month.people.first(where: { $0.athleteID == id }) else { return nil }
        switch kind {
        case .consistent:
            guard let days = person.days else { return nil }
            return person.planned.map { "\(days) of \($0) days" } ?? Self.days(days)
        case .strength:
            return person.topLift.flatMap { gain($0) }
        case .bests:
            return person.newBests.map { $0 == 1 ? "1 new best" : "\($0) new bests" }
        }
    }

    /// One friend's row: "10 of 12 days · Back Squat +14 lb · 3 new bests"; what they don't share
    /// is left out, and a friend whose weights are yet to show is "Stronger".
    static func row(_ person: FriendsMonthRecord.Person) -> String {
        let days = person.days.map { days in
            person.planned.map { "\(days) of \($0) days" } ?? (days == 0 ? "No workouts" : Self.days(days))
        }
        let isStronger = (person.strengthPct ?? 0) >= 0.5
        let strength = person.topLift.flatMap { gain($0) } ?? (isStronger ? String(localized: "Stronger") : nil)
        let bests = person.newBests.flatMap { $0 == 0 ? nil : ($0 == 1 ? "1 new best" : "\($0) new bests") }
        let parts = [days, strength, bests].compactMap { $0 }
        return parts.isEmpty ? "Keeps their month private" : parts.joined(separator: " · ")
    }

    /// "Back Squat +14 lb": the lift whose est. max rose most; nil when that rounds to nothing.
    static func gain(_ lift: FriendsMonthRecord.TopLift, unit: WeightUnit = .current) -> String? {
        guard loadText(lift.gainLb, unit: unit, whole: true) != "0" else { return nil }
        return "\(Catalog.name(lift.exerciseID)) +\(loadLabel(lift.gainLb, unit: unit, whole: true))"
    }
}
