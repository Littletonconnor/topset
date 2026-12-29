import Contracts
import Foundation
import Store

/// Every line finished challenges write, kept apart from the views so each
/// wording is tested. Scores read as points, pace, days or distance, never loads.
enum ChallengeText {
    /// "Bench Press challenge", the one challenge named by its lift.
    static func duel(_ exerciseID: String?) -> String {
        exerciseID.map { "\(Catalog.name($0)) challenge" } ?? "Raise the bar"
    }

    /// "Tug of war with Alex", "Bench Press challenge with Alex": what a result was for.
    static func what(_ result: ChallengeResultRecord) -> String {
        let others = result.members.filter { !$0.me }
        let with = others.isEmpty ? "" : " with \(RaceText.who(others.map { FriendsText.firstName($0.displayName) }))"
        switch result.kind {
        case .week: return "\(RaceText.name(.workouts))\(with)"
        case .miles: return "\(RaceText.name(.distance))\(with)"
        case .minutes: return "\(RaceText.name(.minutes))\(with)"
        case .ball, .bingo, .sun, .relay, .match: return "\(game(result.kind))\(with)"
        case .pushUps, .mostReps, .deck, .hang, .fastestMile, .firstMiles:
            return "\(FeatText.name(result))\(with)"
        case .duel: return "\(duel(result.exerciseID))\(with)"
        }
    }

    /// "Starts Monday", "Starts Jan 4" a week or more off, "Ends today", "1 day left", "5 days left", then "Ended" until its result is in.
    static func timing(startsOn: String, endsOn: String, today: String) -> String {
        if startsOn > today {
            return "Starts \(day(startsOn, from: today))"
        }
        let left = days(from: today, to: endsOn)
        switch left {
        case ..<0: return "Ended"
        case 0: return "Ends today"
        case 1: return "1 day left"
        default: return "\(left) days left"
        }
    }

    /// "Sunday" within a week of `today`, or "Jan 4".
    static func day(_ localDate: String, from today: String) -> String {
        guard (0..<7).contains(days(from: today, to: localDate)), let date = LocalDate.date(from: localDate) else {
            return day(localDate)
        }
        return date.formatted(.dateTime.weekday(.wide))
    }

    /// "Dec 7".
    static func day(_ localDate: String) -> String {
        LocalDate.date(from: localDate).map { $0.formatted(.dateTime.month(.abbreviated).day()) } ?? ""
    }

    /// Days between two dates, 0 for the same one.
    static func days(from: String, to: String) -> Int {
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

    /// "You won Walks and runs", "Alex won Walks and runs", "Tied Walks and runs".
    static func outcome(_ result: ChallengeResultRecord) -> String {
        switch result.kind {
        case .week, .miles, .minutes, .duel, .ball, .bingo, .match, .pushUps, .mostReps, .deck, .hang, .fastestMile,
            .firstMiles:
            break
        case .sun: return result.outcome == .won ? "You kept the sun up" : "The sun went down"
        case .relay: return result.outcome == .won ? "You finished the relay" : "The relay ran out of time"
        }
        let name = Race.Kind(result.kind).map { RaceText.name($0, aim: RaceAim(result)) } ?? "the challenge"
        switch result.outcome {
        case .won: return "You won \(name)"
        case .tied: return "Tied \(name)"
        case .lost:
            let winners = result.members.filter { $0.outcome == .won }.map { FriendsText.firstName($0.displayName) }
            return winners.isEmpty ? "You lost \(name)" : "\(RaceText.who(winners)) won \(name)"
        }
    }

    /// "You 5 mi · Ben 3.1 mi": everyone's score, or the first three and the lifter's own in a bigger one, whose page
    /// has the rest.
    static func scores(_ result: ChallengeResultRecord) -> String {
        let isBig = result.members.count > 4
        return result.members.enumerated().filter { place, member in !isBig || place < 3 || member.me }
            .map { _, member in
                "\(member.me ? "You" : FriendsText.firstName(member.displayName)) "
                    + resultScore(member, kind: result.kind)
            }
            .joined(separator: " · ")
    }

    /// What a member did: days of their plan, points, pace, or distance.
    static func resultScore(_ member: ResultMemberRecord, kind: ChallengeResultRecord.Kind) -> String {
        switch kind {
        case .duel: "+\(tenth(member.gainPct ?? 0))%"
        case .week:
            // A result from before sets were counted has its days, and from before those only its points.
            if let sets = member.sets, let planned = member.plannedSets {
                "\(sets) of \(planned) sets"
            } else if let trained = member.trained, let planned = member.planned {
                "\(trained) of \(planned) days"
            } else {
                points(member.score)
            }
        case .miles: ran(metres: member.metres ?? 0, ofUsual: member.gainPct)
        case .minutes: FriendsText.minutes(Int(member.score))
        case .ball, .bingo, .sun, .relay, .match: gameScore(member, kind: kind)
        case .pushUps, .mostReps, .deck, .hang, .fastestMile, .firstMiles: FeatText.score(member, kind: kind)
        }
    }
}
