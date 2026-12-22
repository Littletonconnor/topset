import Contracts
import Foundation
import Store

/// Every line the challenge screens write, kept apart from the views so each
/// wording is tested. Scores read as points, pace, days or distance, never loads.
enum ChallengeText {
    /// Every kind's full name, one friend or a group, workouts or miles:
    /// "Workouts duel", "Lift duel", "Workouts race", "Miles together".
    static func kindName(_ kind: ChallengeKind) -> String {
        switch kind {
        case .week: "Workouts duel"
        case .both: "Week together"
        case .duel: "Lift duel"
        case .league: "Workouts race"
        case .goal: "Workouts together"
        case .miles: "\(ChallengeArrival.distanceTitle) duel"
        case .milesGoal: "\(ChallengeArrival.distanceTitle) together"
        case .milesRace: "\(ChallengeArrival.distanceTitle) race"
        }
    }

    /// What each kind is, for the Challenge sheet.
    static func kindDetail(_ kind: ChallengeKind) -> String {
        switch kind {
        case .week: "Who trains more of their own plan this week."
        case .both: "You each keep your own plan this week. No winner: you make it together or not at all."
        case .duel: "Who gains more on one lift, judged against the usual pace for each level."
        case .league: "Points every week for 12 weeks, with a season champion."
        case .goal: "Everyone's planned days for a month, as one team. No winner."
        case .miles: "Who runs farther this week. Even it out to judge each against their own usual week."
        case .milesGoal: "One distance for the month, run together. No ranking."
        case .milesRace: "Who runs farthest over 4 weeks, with a winner each week."
        }
    }

    /// "Bench press duel", "Workouts duel", for a challenge's title.
    static func title(_ kind: ChallengeKind, exerciseID: String?) -> String {
        guard kind == .duel, let exerciseID else { return kindName(kind) }
        return "\(Catalog.name(exerciseID)) duel"
    }

    /// "with Alex", "5 people".
    static func who(_ members: [ChallengeMemberRecord]) -> String {
        let others = members.filter { !$0.me }
        guard others.count == 1, let other = others.first else { return "\(members.count) people" }
        return "with \(FriendsText.firstName(other.displayName))"
    }

    /// "Alex challenged you to a workouts duel", or "You challenged Alex" while waiting on them.
    static func invite(_ challenge: ChallengeRecord) -> String {
        let starter = challenge.members.first { $0.athleteID == challenge.invitedBy }
        let what =
            challenge.kind == .duel
            ? "a \(title(.duel, exerciseID: challenge.exerciseID).lowercased())" : article(challenge.kind)
        if starter?.me == true {
            let waiting = challenge.members.filter { !$0.me && $0.state == .invited }
            guard waiting.count == 1, let one = waiting.first else {
                return "Waiting on \(waiting.count) friends to accept"
            }
            return "Waiting on \(FriendsText.firstName(one.displayName)) to accept"
        }
        return "\(FriendsText.firstName(starter?.displayName ?? "A friend")) challenged you to \(what)"
    }

    private static func article(_ kind: ChallengeKind) -> String {
        switch kind {
        case .week: "a workouts duel"
        case .both: "a week together"
        case .duel: "a lift duel"
        case .league: "a workouts race"
        case .goal: "workouts together"
        case .miles: "a \(ChallengeArrival.distanceWord) duel"
        case .milesGoal: "\(ChallengeArrival.distanceWord) together"
        case .milesRace: "a \(ChallengeArrival.distanceWord) race"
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

    /// "240 points", "↑3.1% · 2.1× usual pace", "9 of 12 days".
    static func score(_ member: ChallengeMemberRecord, kind: ChallengeKind) -> String? {
        switch kind {
        case .week, .league:
            return member.score.map { points($0) }
        case .duel:
            guard let pace = member.score, let gain = member.gainPct else { return nil }
            return "↑\(tenth(gain))% · \(tenth(pace))× usual pace"
        case .goal, .both:
            guard let trained = member.trained, let planned = member.planned else { return nil }
            return "\(trained) of \(planned) days"
        case .miles, .milesGoal, .milesRace:
            return member.metres.map { ran(metres: $0, ofUsual: member.gainPct) }
        }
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

    /// "You won the workouts duel", "Alex won the lift duel", "Tied", "Goal reached".
    static func outcome(_ result: ChallengeResultRecord) -> String {
        let what: String
        switch result.kind {
        case .week: what = "the workouts duel"
        case .duel: what = "the lift duel"
        case .leagueWeek: what = "the race week"
        case .season: what = "the season"
        case .goal: return result.outcome == .won ? "Goal reached" : "Goal missed"
        case .both: return result.outcome == .won ? "You both kept the week" : "Missed the week together"
        case .miles: what = "the \(ChallengeArrival.distanceWord) duel"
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

    /// A result member's score: points, pace, days for a goal, or distance.
    static func resultScore(_ member: ResultMemberRecord, kind: ChallengeResultRecord.Kind) -> String {
        switch kind {
        case .duel: "↑\(tenth(member.gainPct ?? 0))% · \(tenth(member.score))× usual pace"
        case .goal: member.score == 1 ? "1 day" : "\(Int(member.score.rounded())) days"
        case .both: "\(member.trained ?? 0) of \(member.planned ?? 0) days"
        case .miles, .milesGoal, .milesWeek, .milesRace: ran(metres: member.metres ?? 0, ofUsual: member.gainPct)
        case .week, .leagueWeek, .season: points(member.score)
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
