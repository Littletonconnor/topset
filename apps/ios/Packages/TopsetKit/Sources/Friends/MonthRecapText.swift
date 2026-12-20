import Contracts
import Foundation
import Store
import Training

/// Every line the month recap writes, kept apart from the views so each
/// wording is tested. Each lifter is compared with their own month before
/// and their own plan, never with someone else's weights.
enum MonthRecapText {
    /// "November".
    static func monthName(_ month: Date) -> String {
        month.formatted(.dateTime.month(.wide))
    }

    /// "2026-11", the server's name for the month.
    static func key(_ month: Date, calendar: Calendar = .iso) -> String {
        String(LocalDate.string(for: month, calendar: calendar).prefix(7))
    }

    /// "12 days" or "1 day".
    static func days(_ count: Int) -> String {
        count == 1 ? "1 day" : "\(count) days"
    }

    /// "3 more than October", "2 fewer than October", "Same as October"; nil
    /// when the month before had none.
    static func versus(_ recap: MonthRecap, calendar: Calendar = .iso) -> String? {
        guard recap.daysBefore > 0 else { return nil }
        let before = calendar.date(byAdding: .month, value: -1, to: recap.month) ?? recap.month
        let name = monthName(before)
        let change = recap.days - recap.daysBefore
        if change == 0 { return "Same as \(name)" }
        return change > 0 ? "\(change) more than \(name)" : "\(-change) fewer than \(name)"
    }

    /// "14 workouts · 212 sets · 3 new bests".
    static func figures(_ recap: MonthRecap) -> String {
        let workouts = recap.workouts == 1 ? "1 workout" : "\(recap.workouts) workouts"
        let sets = recap.sets == 1 ? "1 set" : "\(recap.sets) sets"
        let bests: String? =
            switch recap.newBests {
            case 0: nil
            case 1: "1 new best"
            default: "\(recap.newBests) new bests"
            }
        return [workouts, sets, bests].compactMap { $0 }.joined(separator: " · ")
    }

    /// "Est. max 225 → 235 lb".
    static func moved(_ lift: MonthRecap.Lift, unit: WeightUnit = .current) -> String {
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

    /// Who won, first names joined: "Ben", "Ana and Ben", "You and Ben".
    static func winners(_ kind: FriendsMonthRecord.AwardKind, in month: FriendsMonthRecord) -> String? {
        let ids = month.awards.filter { $0.kind == kind }.map(\.athleteID)
        let names = month.people.filter { ids.contains($0.athleteID) }.map {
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
        let days = person.days.map { days in person.planned.map { "\(days) of \($0) days" } ?? Self.days(days) }
        let strength = person.strengthPct.map { $0 >= 0 ? "+\(percent($0))" : "−\(percent(-$0))" }
        let bests = person.newBests.flatMap { $0 == 0 ? nil : ($0 == 1 ? "1 new best" : "\($0) new bests") }
        let parts = [days, strength, bests].compactMap { $0 }
        return parts.isEmpty ? "Keeps their month private" : parts.joined(separator: " · ")
    }

    /// "3.4%", "12%": a tenth under 10, whole above.
    static func percent(_ value: Double) -> String {
        value < 10 ? "\(value.formatted(.number.precision(.fractionLength(0...1))))%" : "\(Int(value.rounded()))%"
    }

    /// The share card for the month: "12 days", "3 new bests · Back Squat +4%".
    static func moment(_ recap: MonthRecap) -> ShareMoment {
        let top = recap.lifts.first
        let bests: String? =
            recap.newBests == 0 ? nil : (recap.newBests == 1 ? "1 new best" : "\(recap.newBests) new bests")
        let lift = top.map { "\($0.name) +\($0.percent)%" }
        let detail = [bests, lift].compactMap { $0 }.joined(separator: " · ")
        let workouts = recap.workouts == 1 ? "1 workout" : "\(recap.workouts) workouts"
        return ShareMoment(
            kind: .month, kicker: monthName(recap.month), title: workouts, exerciseID: top?.exerciseID,
            headline: days(recap.days), headlineWithoutWeights: days(recap.days),
            detail: detail.isEmpty ? figures(recap) : detail,
            detailWithoutWeights: detail.isEmpty ? figures(recap) : detail)
    }
}
