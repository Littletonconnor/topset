import Contracts
import Foundation
import Store

/// How every challenge reads as one row, whatever its kind: what and with
/// whom, the score in words, and at most one small graphic. Ranks show only
/// inside a league. Kept apart from the views so each wording is tested.
enum ChallengeRowText {
    /// Where a row sits: waiting on the reader, running, or waiting on a friend.
    enum Group: Int, Comparable {
        case needsYou, running, waiting
        static func < (lhs: Group, rhs: Group) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    static func group(_ challenge: ChallengeRecord) -> Group {
        guard challenge.state == .invited else { return .running }
        return challenge.members.first(where: \.me)?.state == .invited ? .needsYou : .waiting
    }

    /// Whether anything needs an answer or is running, without sorting.
    static func isEmpty(_ challenges: ChallengesRecord) -> Bool {
        challenges.invites.isEmpty && challenges.running.isEmpty
    }

    /// The non-empty groups in order: needs you, running, waiting, each
    /// soonest ending first. The phone stores both lists already sorted, so
    /// this only splits invites.
    static func groups(_ challenges: ChallengesRecord) -> [(Group, [ChallengeRecord])] {
        let needsYou = challenges.invites.filter { group($0) == .needsYou }
        let waiting = challenges.invites.filter { group($0) != .needsYou }
        return [(Group.needsYou, needsYou), (.running, challenges.running), (.waiting, waiting)].filter {
            !$0.1.isEmpty
        }
    }

    /// Every row in group order, as on the tab.
    static func ordered(_ challenges: ChallengesRecord) -> [ChallengeRecord] {
        groups(challenges).flatMap(\.1)
    }

    private static func others(_ challenge: ChallengeRecord) -> [ChallengeMemberRecord] {
        challenge.members.filter { !$0.me && $0.state != .left }
    }

    /// "Workouts duel with Riley", "Back Squat duel with Riley", "Workouts race with Maya and 4 more",
    /// "Workouts together in December": the kind's plain name, then who or when.
    static func title(_ challenge: ChallengeRecord) -> String {
        let names = others(challenge).map { FriendsText.firstName($0.displayName) }
        let with: String =
            switch names.count {
            case 0: ""
            case 1: " with \(names[0])"
            default: " with \(names[0]) and \(names.count - 1) more"
            }
        switch challenge.kind {
        case .week: return "Workouts duel\(with)"
        case .both: return "Week together\(with)"
        case .duel: return "\(ChallengeText.title(.duel, exerciseID: challenge.exerciseID))\(with)"
        case .miles: return "\(ChallengeArrival.distanceTitle) duel\(with)"
        case .league: return "Workouts race\(with)"
        case .milesRace: return "\(ChallengeArrival.distanceTitle) race\(with)"
        case .goal: return "Workouts together in \(month(challenge.startsOn))"
        case .milesGoal: return "\(ChallengeArrival.distanceTitle) together in \(month(challenge.startsOn))"
        }
    }

    /// "December", from the month number in "2026-12-14": a lookup, no date parsing or formatting per row.
    private static func month(_ date: String) -> String {
        let parts = date.split(separator: "-")
        guard parts.count == 3, let number = Int(parts[1]), (1...12).contains(number) else { return "This month" }
        return monthNames[number - 1]
    }

    private static let monthNames = Calendar.current.standaloneMonthSymbols

    /// The score in words, then the time: "You 240 · Riley 180 · 3 days left", "Sent · waiting for Riley".
    /// Beside the graphic, which shows the score, the time alone.
    static func detail(_ challenge: ChallengeRecord, today: String, besideGraphic: Bool = false) -> String {
        let timing = ChallengeText.timing(startsOn: challenge.startsOn, endsOn: challenge.endsOn, today: today)
        switch group(challenge) {
        case .needsYou: return "\(ChallengeGuide.length(challenge.kind)) · \(timing)"
        case .waiting:
            let waiting = others(challenge).filter { $0.state == .invited }
            return waiting.count == 1
                ? "Sent · waiting for \(FriendsText.firstName(waiting[0].displayName))"
                : "Sent · waiting for \(waiting.count) friends"
        case .running: break
        }
        guard !besideGraphic, let score = score(challenge) else { return timing }
        return "\(score) · \(timing)"
    }

    private static func score(_ challenge: ChallengeRecord) -> String? {
        let me = challenge.members.first(where: \.me)
        let other = others(challenge).first
        switch challenge.kind {
        case .week:
            guard let mine = me?.score, let theirs = other?.score, let other else { return nil }
            return "You \(Int(mine.rounded())) · \(FriendsText.firstName(other.displayName)) \(Int(theirs.rounded()))"
        case .duel:
            guard let mine = me?.gainPct, let theirs = other?.gainPct, let other else { return nil }
            return "You \(signed(mine)) · \(FriendsText.firstName(other.displayName)) \(signed(theirs))"
        case .miles:
            guard let mine = me?.metres, let theirs = other?.metres, let other else { return nil }
            let name = FriendsText.firstName(other.displayName)
            return "You \(ChallengeText.distance(mine)) · \(name) \(ChallengeText.distance(theirs))"
        case .both:
            guard let mine = me?.trained, let theirs = other?.trained, let other else { return nil }
            let name = FriendsText.firstName(other.displayName)
            return "You \(mine) of \(me?.planned ?? 0) · \(name) \(theirs) of \(other.planned ?? 0)"
        case .league, .milesRace:
            guard let place = place(challenge) else { return nil }
            return "You’re \(place)\(suffix(place)) this week"
        case .goal:
            let trained = challenge.members.compactMap(\.trained).reduce(0, +)
            let planned = challenge.members.compactMap(\.planned).reduce(0, +)
            return planned > 0 ? "\(trained) of \(planned) days" : nil
        case .milesGoal:
            return ChallengeText.goalProgress(challenge)
        }
    }

    /// The reader's place in a league or miles race this week, by score.
    static func place(_ challenge: ChallengeRecord) -> Int? {
        guard let mine = challenge.members.first(where: \.me)?.score else { return nil }
        return challenge.members.filter { $0.state == .joined && ($0.score ?? 0) > mine }.count + 1
    }

    private static func suffix(_ place: Int) -> String {
        switch (place % 10, place % 100) {
        case (1, let teen) where teen != 11: "st"
        case (2, let teen) where teen != 12: "nd"
        case (3, let teen) where teen != 13: "rd"
        default: "th"
        }
    }

    /// "+2.1%", "−0.4%".
    static func signed(_ percent: Double) -> String {
        percent < 0 ? "−\(ChallengeText.tenth(-percent))%" : "+\(ChallengeText.tenth(percent))%"
    }

    /// Two bars for a game between two people, the larger one full: the reader's, then the friend's.
    static func bars(_ challenge: ChallengeRecord) -> (mine: Double, theirs: Double)? {
        guard group(challenge) == .running, challenge.kind.isPair,
            let me = challenge.members.first(where: \.me), let other = others(challenge).first
        else { return nil }
        let value: (ChallengeMemberRecord) -> Double = { member in
            switch challenge.kind {
            case .duel: max(0, member.gainPct ?? 0)
            case .miles: member.metres ?? 0
            default: member.score ?? 0
            }
        }
        // Both have their own plan to finish, so each bar fills with their own days.
        if challenge.kind == .both { return (share(me), share(other)) }
        let top = max(value(me), value(other))
        guard top > 0 else { return (0, 0) }
        return (value(me) / top, value(other) / top)
    }

    /// The part of their planned days a member trained, 0 to 1.
    private static func share(_ member: ChallengeMemberRecord) -> Double {
        guard let planned = member.planned, planned > 0 else { return 0 }
        return min(1, Double(member.trained ?? 0) / Double(planned))
    }

    /// Whether the score can be drawn: not in a race, nor before anyone has scored.
    static func hasGraphic(_ challenge: ChallengeRecord) -> Bool {
        if let bars = bars(challenge) { return max(bars.mine, bars.theirs) > 0 }
        return (fill(challenge) ?? 0) > 0
    }

    /// One bar for a goal together or a miles goal: the share reached, 0 to 1.
    static func fill(_ challenge: ChallengeRecord) -> Double? {
        guard group(challenge) == .running else { return nil }
        switch challenge.kind {
        case .goal:
            let planned = challenge.members.compactMap(\.planned).reduce(0, +)
            let trained = challenge.members.compactMap(\.trained).reduce(0, +)
            return planned > 0 ? min(1, Double(trained) / Double(planned)) : nil
        case .milesGoal:
            guard let goal = challenge.goalM, goal > 0 else { return nil }
            return min(1, challenge.members.compactMap(\.metres).reduce(0, +) / goal)
        default: return nil
        }
    }
}
