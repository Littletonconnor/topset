import Contracts
import Foundation
import Store

/// Every line races and finished challenges write, kept apart from the views so each
/// wording is tested. Scores read as points, pace, days or distance, never loads.
enum ChallengeText {
    /// "Bench Press duel", the one challenge named by its lift.
    static func duel(_ exerciseID: String?) -> String {
        exerciseID.map { "\(Catalog.name($0)) duel" } ?? "Lift duel"
    }

    /// "Race with Alex", "Bench Press duel with Alex", "12-week race": what a result was for.
    static func what(_ result: ChallengeResultRecord) -> String {
        let others = result.members.filter { !$0.me }
        let with = others.count == 1 ? others.first.map { " with \(FriendsText.firstName($0.displayName))" } ?? "" : ""
        switch result.kind {
        case .week, .miles: return "Race\(with)"
        case .both: return "Week together\(with)"
        case .duel: return "\(duel(result.exerciseID))\(with)"
        case .leagueWeek: return "12-week race, one week"
        case .season: return "12-week race"
        case .goal: return "Workouts together"
        case .milesGoal: return "\(ChallengeArrival.distanceTitle) together"
        case .milesWeek: return "4-week \(ChallengeArrival.distanceWord) race, one week"
        case .milesRace: return "4-week \(ChallengeArrival.distanceWord) race"
        }
    }

    /// "Starts Monday", "Ends today", "1 day left", "5 days left".
    static func timing(startsOn: String, endsOn: String, today: String) -> String {
        if startsOn > today {
            guard let start = LocalDate.date(from: startsOn, calendar: .current) else { return "Starts soon" }
            return "Starts \(start.formatted(.dateTime.weekday(.wide)))"
        }
        let left = days(from: today, to: endsOn)
        switch left {
        case ..<1: return "Ends today"
        case 1: return "1 day left"
        default: return "\(left) days left"
        }
    }

    private static func days(from: String, to: String) -> Int {
        guard let start = LocalDate.date(from: from), let end = LocalDate.date(from: to) else { return 0 }
        return Calendar.current.dateComponents([.day], from: start, to: end).day ?? 0
    }

    /// "300 points", "1 point".
    static func points(_ value: Double) -> String {
        let whole = Int(value.rounded())
        return whole == 1 ? "1 point" : "\(whole) points"
    }

    /// "3.1", "2" for a whole number.
    static func tenth(_ value: Double) -> String {
        let text = String(format: "%.1f", value)
        return text.hasSuffix(".0") ? String(text.dropLast(2)) : text
    }

    /// "You won the race", "Alex won the lift duel", "Tied", "Goal reached".
    static func outcome(_ result: ChallengeResultRecord) -> String {
        let what: String
        switch result.kind {
        case .week, .miles: what = "the race"
        case .duel: what = "the lift duel"
        case .leagueWeek: what = "the race week"
        case .season: what = "the season"
        case .goal: return result.outcome == .won ? "Goal reached" : "Goal missed"
        case .both: return result.outcome == .won ? "You both kept the week" : "Missed the week together"
        case .milesGoal:
            let name = ChallengeArrival.distanceTitle
            return result.outcome == .won ? "\(name) goal reached" : "\(name) goal missed"
        case .milesWeek: what = "the \(ChallengeArrival.distanceWord) week"
        case .milesRace: what = "the \(ChallengeArrival.distanceWord) race"
        }
        switch result.outcome {
        case .won: return "You won \(what)"
        case .tied: return "Tied \(what)"
        case .lost:
            let winner = result.members.first { $0.outcome == .won }
            return winner.map { "\(FriendsText.firstName($0.displayName)) won \(what)" } ?? "You lost \(what)"
        }
    }

    /// What a member did: days of their plan, points, pace, or distance.
    static func resultScore(_ member: ResultMemberRecord, kind: ChallengeResultRecord.Kind) -> String {
        switch kind {
        case .duel: "↑\(tenth(member.gainPct ?? 0))% · \(tenth(member.score))× usual pace"
        case .goal: member.score == 1 ? "1 day" : "\(Int(member.score.rounded())) days"
        case .both, .week:
            // A result from before days were kept has only its points.
            if let trained = member.trained, let planned = member.planned {
                "\(trained) of \(planned) days"
            } else {
                points(member.score)
            }
        case .miles, .milesGoal, .milesWeek, .milesRace: ran(metres: member.metres ?? 0, ofUsual: member.gainPct)
        case .leagueWeek, .season: points(member.score)
        }
    }

    /// "You lead Alex 4–3", "Alex leads 3–1", "You and Alex are even 2–2", with ", 1 tied"; nil before any.
    static func record(_ record: HeadToHeadRecord?, name: String) -> String? {
        guard let record, record.won + record.lost + record.tied > 0 else { return nil }
        let first = FriendsText.firstName(name)
        let score = "\(max(record.won, record.lost))–\(min(record.won, record.lost))"
        let lead: String
        if record.won > record.lost {
            lead = "You lead \(first) \(score)"
        } else if record.lost > record.won {
            lead = "\(first) leads \(score)"
        } else {
            lead = "You and \(first) are even \(record.won)–\(record.lost)"
        }
        return record.tied == 0 ? lead : "\(lead), \(record.tied) tied"
    }
}
