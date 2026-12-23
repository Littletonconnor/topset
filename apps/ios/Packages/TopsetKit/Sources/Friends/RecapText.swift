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

    /// The bars over a recap's weeks or months: "Nov 2" for a week, "N" for a month.
    static func bars(_ recap: TrainingRecap) -> [ShareMoment.Bar] {
        recap.parts.map { part in
            let label =
                switch recap.period {
                case .month: part.start.formatted(.dateTime.month(.abbreviated).day())
                case .year: part.start.formatted(.dateTime.month(.narrow))
                }
            return ShareMoment.Bar(label: label, value: part.days)
        }
    }

    /// What VoiceOver reads for the bars: "Days trained each week: Nov 1, 1. Nov 2, 3."
    static func barsSpoken(_ recap: TrainingRecap) -> String {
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

    /// The figure that won it, for the winner shown first: "12 of 12 days", "+3.4% est. max", "5 new bests".
    static func winningFigure(_ kind: FriendsMonthRecord.AwardKind, in month: FriendsMonthRecord) -> String? {
        let id = month.awards.first { $0.kind == kind }?.athleteID
        guard let person = month.people.first(where: { $0.athleteID == id }) else { return nil }
        switch kind {
        case .consistent:
            guard let days = person.days else { return nil }
            return person.planned.map { "\(days) of \($0) days" } ?? Self.days(days)
        case .strength:
            return person.strengthPct.map { "+\(percent($0)) est. max" }
        case .bests:
            return person.newBests.map { $0 == 1 ? "1 new best" : "\($0) new bests" }
        }
    }

    /// One friend's row: "10 of 12 days · +2.1% · 3 new bests"; what they don't share is left out.
    static func row(_ person: FriendsMonthRecord.Person) -> String {
        let days = person.days.map { days in
            person.planned.map { "\(days) of \($0) days" } ?? (days == 0 ? "No workouts" : Self.days(days))
        }
        let strength = person.strengthPct.map { $0 >= 0 ? "+\(percent($0))" : "−\(percent(-$0))" }
        let bests = person.newBests.flatMap { $0 == 0 ? nil : ($0 == 1 ? "1 new best" : "\($0) new bests") }
        let parts = [days, strength, bests].compactMap { $0 }
        return parts.isEmpty ? "Keeps their month private" : parts.joined(separator: " · ")
    }

    /// "3.4%", "12%": a tenth under 10, whole above.
    static func percent(_ value: Double) -> String {
        value < 10 ? "\(value.formatted(.number.precision(.fractionLength(0...1))))%" : "\(Int(value.rounded()))%"
    }

    /// The share card for a recap: "November", "12 days", its bars and the lifts that moved, in percent.
    static func moment(_ recap: TrainingRecap) -> ShareMoment {
        let kind: ShareMoment.Kind =
            switch recap.period {
            case .month: .month
            case .year: .year
            }
        let title = days(recap.days)
        let detail = figures(recap)
        return ShareMoment(
            kind: kind, kicker: name(recap.period), title: title, exerciseID: recap.lifts.first?.exerciseID,
            headline: title, headlineWithoutWeights: title, detail: detail, detailWithoutWeights: detail,
            lines: recap.lifts.map { lift in
                ShareMoment.Line(
                    name: lift.name, figure: "+\(lift.percent)%", figureWithoutWeights: "+\(lift.percent)%")
            },
            bars: bars(recap))
    }
}
