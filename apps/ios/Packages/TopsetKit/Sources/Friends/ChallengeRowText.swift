import Contracts
import Foundation
import Store

/// A running challenge's name, for Friends and Workout complete: one between
/// two people by who it is with, and the older kinds by theirs until they end.
enum ChallengeRowText {
    private static func others(_ challenge: ChallengeRecord) -> [ChallengeMemberRecord] {
        challenge.members.filter { !$0.me && $0.state != .left }
    }

    /// "Tug of war with Riley", "Back Squat challenge with Riley", "12-week race with Maya and 4 more",
    /// "Workouts together in December": what it is, then who or when.
    static func title(_ challenge: ChallengeRecord) -> String {
        let names = others(challenge).map { FriendsText.firstName($0.displayName) }
        let with: String =
            switch names.count {
            case 0: ""
            case 1: " with \(names[0])"
            default: " with \(names[0]) and \(names.count - 1) more"
            }
        switch challenge.kind {
        case .week: return "\(RaceText.name(.workouts))\(with)"
        case .miles: return "\(RaceText.name(.distance))\(with)"
        case .minutes: return "\(RaceText.name(.minutes))\(with)"
        case .ball: return "\(ChallengeText.game(.ball))\(with)"
        case .bingo: return "\(ChallengeText.game(.bingo))\(with)"
        case .sun: return "\(ChallengeText.game(.sun))\(with)"
        case .relay: return "\(ChallengeText.game(.relay))\(with)"
        case .match: return "\(ChallengeText.game(.match))\(with)"
        case .pushUps, .mostReps, .deck, .hang, .fastestMile, .firstMiles:
            return "\(FeatText.name(challenge))\(with)"
        case .both: return "Week together\(with)"
        case .duel: return "\(ChallengeText.duel(challenge.exerciseID))\(with)"
        case .league: return "12-week race\(with)"
        case .milesRace: return "4-week \(ChallengeArrival.distanceWord) race\(with)"
        case .goal: return "Workouts together in \(month(challenge.startsOn))"
        case .milesGoal: return "\(ChallengeArrival.distanceTitle) together in \(month(challenge.startsOn))"
        }
    }

    // MARK: Where it stands

    enum Stage: Equatable {
        /// The lifter owes an answer to this person.
        case asked(String)
        /// Nobody else has said yes.
        case waiting([String])
        case on
    }

    static func stage(_ challenge: ChallengeRecord) -> Stage {
        guard challenge.state == .invited else { return .on }
        if challenge.members.first(where: \.me)?.state == .invited {
            let who = challenge.members.first { $0.athleteID == challenge.invitedBy } ?? others(challenge).first
            return .asked(FriendsText.firstName(who?.displayName ?? ""))
        }
        return .waiting(others(challenge).filter { $0.state == .invited }.map { FriendsText.firstName($0.displayName) })
    }

    /// Its page's title: "Waiting for Justin", "Justin asked you", "3 workouts to go together", "4 days left".
    static func heading(_ challenge: ChallengeRecord, today: String) -> String {
        switch stage(challenge) {
        case .asked(let name): return String(localized: "\(name) asked you")
        case .waiting(let names):
            switch names.count {
            case 0: return String(localized: "Waiting for an answer")
            case 1: return String(localized: "Waiting for \(names[0])")
            default: return String(localized: "Waiting for \(names.count) friends")
            }
        case .on:
            let time = ChallengeText.timing(startsOn: challenge.startsOn, endsOn: challenge.endsOn, today: today)
            guard challenge.kind == .both, challenge.startsOn <= today, let owed = left(challenge) else { return time }
            switch owed {
            case 0: return String(localized: "You’ve both kept the week")
            case 1: return String(localized: "1 workout to go together")
            default: return String(localized: "\(owed) workouts to go together")
            }
        }
    }

    /// Its row's second line: who it waits for, or where it stands and how long is left.
    static func detail(_ challenge: ChallengeRecord, today: String) -> String {
        let stands = heading(challenge, today: today)
        guard stage(challenge) == .on else { return stands }
        let time = ChallengeText.timing(startsOn: challenge.startsOn, endsOn: challenge.endsOn, today: today)
        return stands == time ? time : "\(stands) · \(time)"
    }

    /// Workouts everyone still owes their own plan; nil before the server has counted.
    private static func left(_ challenge: ChallengeRecord) -> Int? {
        let counted = challenge.members.filter { $0.state == .joined && $0.planned != nil }
        guard !counted.isEmpty else { return nil }
        return counted.reduce(0) { $0 + max(0, ($1.planned ?? 0) - ($1.trained ?? 0)) }
    }

    /// How it is won, in a sentence.
    static func rule(_ kind: ChallengeKind) -> String {
        switch kind {
        case .both: String(localized: "You’re on the same side. Finish your own planned workouts, both of you.")
        case .goal: String(localized: "Every workout anyone does counts toward one total.")
        case .league: String(localized: "Twelve weeks. Keeping to your own plan scores each week.")
        case .milesGoal: String(localized: "Everyone’s distance adds up to one goal.")
        case .milesRace: String(localized: "Furthest after four weeks wins.")
        case .week: RaceText.rule(.workouts)
        case .duel: RaceText.rule(.lift)
        case .miles: RaceText.rule(.distance)
        case .minutes: RaceText.rule(.minutes)
        case .ball: RaceText.rule(.ball)
        case .bingo: RaceText.rule(.bingo)
        case .sun: RaceText.rule(.sun)
        case .relay: RaceText.rule(.relay)
        case .match: RaceText.rule(.match)
        case .pushUps, .mostReps, .deck, .hang, .fastestMile, .firstMiles:
            Race.Kind(kind).map(RaceText.rule) ?? ""
        }
    }

    /// Under someone's name on its page: "Hasn’t answered yet", "2 of 3 workouts", "8.4 mi", "2.6% stronger".
    static func line(_ member: ChallengeMemberRecord, kind: ChallengeKind) -> String {
        switch member.state {
        case .invited: return member.me ? String(localized: "Your answer") : String(localized: "Hasn’t answered yet")
        case .left: return String(localized: "Left")
        case .joined: break
        }
        if let trained = member.trained, let planned = member.planned {
            return String(localized: "\(trained) of \(planned) workouts")
        }
        if let metres = member.totalM ?? member.metres { return FriendsText.distance(metres) }
        if let gain = member.gainPct, gain > 0 { return String(localized: "\(ChallengeText.tenth(gain))% stronger") }
        return String(localized: "Joined")
    }

    /// A running club's second line: "4 people · 38 mi this month".
    static func group(_ club: ClubRecord) -> String {
        let count = club.members.count { $0.state == .joined }
        let distance = String(localized: "\(FriendsText.distance(club.metres)) this month")
        return count < 2 ? distance : String(localized: "\(count) people · \(distance)")
    }

    /// "December", from the month number in "2026-12-14": a lookup, no date parsing or formatting per row.
    private static func month(_ date: String) -> String {
        let parts = date.split(separator: "-")
        guard parts.count == 3, let number = Int(parts[1]), (1...12).contains(number) else { return "This month" }
        return monthNames[number - 1]
    }

    private static let monthNames = Calendar.current.standaloneMonthSymbols
}
