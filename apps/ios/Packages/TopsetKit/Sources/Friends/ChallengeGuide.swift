import Contracts
import Foundation
import Store

/// What each kind of challenge is, in plain words: its glyph, how long it
/// runs, one line on how you win for the start sheet, and three steps for
/// "How it works", shown once per kind and always behind ⓘ. Kept apart from
/// the views so each wording is tested.
enum ChallengeGuide {
    struct Step: Hashable {
        let title: String
        let detail: String
    }

    /// Who a challenge is with: the start sheet's switch.
    enum Who: Hashable, CaseIterable {
        case friend, group

        var title: String {
            switch self {
            case .friend: String(localized: "One friend")
            case .group: String(localized: "A group")
            }
        }
    }

    /// The kinds for lifting, then for running, in the start sheet's order.
    static let lifting: [ChallengeKind] = [.both, .week, .duel, .league, .goal]
    static let running: [ChallengeKind] = [.miles, .milesRace, .milesGoal]

    /// What one side of the start sheet offers, lifting then running.
    static func kinds(_ who: Who) -> (lifting: [ChallengeKind], running: [ChallengeKind]) {
        switch who {
        case .friend: ([.both, .week, .duel], [.miles])
        case .group: ([.league, .goal], [.milesRace])
        }
    }

    /// Whether a kind is played against one friend or with a group.
    static func who(_ kind: ChallengeKind) -> Who { kind.isPair ? .friend : .group }

    /// A kind's name under its side of the switch, where "with one friend" or
    /// "with a group" is already said: "Workouts", "A lift", "Workouts race".
    static func shortName(_ kind: ChallengeKind) -> String {
        switch kind {
        case .week: "Workouts"
        case .both: "Week together"
        case .duel: "A lift"
        case .miles: ChallengeArrival.distanceTitle
        case .league, .goal, .milesGoal, .milesRace: ChallengeText.kindName(kind)
        }
    }

    /// How you win in a few words, for the start sheet's rows.
    static func short(_ kind: ChallengeKind) -> String {
        switch kind {
        case .week: "More of your own plan wins."
        case .both: "Both do your plans. No winner."
        case .duel: "Bigger est. max gain, paced by level."
        case .league: "Points for planned days done."
        case .goal: "One target from everyone’s plans."
        case .miles: "More \(ChallengeArrival.distanceWord) by Sunday."
        case .milesGoal: "One \(ChallengeArrival.distanceWord) goal for the month."
        case .milesRace: "Most \(ChallengeArrival.distanceWord) in 4 weeks."
        }
    }

    /// The swipe set on an empty Challenges screen: lifting, then running.
    static let gallery: [ChallengeKind] = [.week, .both, .duel, .league, .goal, .miles, .milesRace, .milesGoal]

    /// A gallery card's how-you-win line. Miles together starts as a monthly group.
    static func galleryLine(_ kind: ChallengeKind) -> String {
        kind == .milesGoal ? "One \(ChallengeArrival.distanceWord) goal, every month." : short(kind)
    }

    /// Who plays and for how long, under a gallery card: "One friend · 7 days".
    static func galleryDetail(_ kind: ChallengeKind) -> String {
        let players =
            switch kind {
            case .week, .both, .duel, .miles: "One friend"
            case .league: "Up to 12 people"
            case .milesRace: "Up to 30 people"
            case .goal, .milesGoal: "A group"
            }
        let runs = kind == .milesGoal ? "every month" : length(kind)
        return "\(players) · \(runs)"
    }

    /// The dock button under a gallery card: "Start a workouts duel".
    static func startTitle(_ kind: ChallengeKind) -> String {
        switch kind {
        case .week: "Start a workouts duel"
        case .both: "Start a week together"
        case .duel: "Start a lift duel"
        case .league: "Start a workouts race"
        case .goal: "Start workouts together"
        case .miles: "Start a \(ChallengeArrival.distanceWord) duel"
        case .milesRace: "Start a \(ChallengeArrival.distanceWord) race"
        case .milesGoal: "Start \(ChallengeArrival.distanceWord) together"
        }
    }

    static func symbol(_ kind: ChallengeKind) -> String {
        switch kind {
        case .week: "calendar"
        case .both: "person.2.circle"
        case .duel: "dumbbell"
        case .league: "trophy"
        case .goal: "person.2"
        case .miles: "figure.run"
        case .milesGoal: "target"
        case .milesRace: "flag.pattern.checkered"
        }
    }

    /// "7 days", "4 or 8 weeks".
    static func length(_ kind: ChallengeKind) -> String {
        switch kind {
        case .week, .miles, .both: "7 days"
        case .duel: "4 or 8 weeks"
        case .league: "12 weeks"
        case .milesRace: "4 weeks"
        case .goal, .milesGoal: "1 month"
        }
    }

    /// How you win, in one sentence.
    static func line(_ kind: ChallengeKind) -> String {
        switch kind {
        case .week: "Who gets through more of their own plan, Monday to Sunday."
        case .both: "Each of you trains your own plan this week; the week counts once you both have."
        case .duel: "Who gains more est. max on one lift, paced by level so any two lifters play fair."
        case .league: "Up to 12 people. Points each week for planned days done; a champion after 12 weeks."
        case .goal: "One target for the month: everyone’s planned days added up. No winner."
        case .miles:
            "Most \(ChallengeArrival.distanceWord) by Sunday wins, or the biggest jump over your own usual week."
        case .milesGoal: "One distance for the month, run together. No ranking."
        case .milesRace:
            "Up to 30 people. Each week’s farthest runner takes the week; most \(ChallengeArrival.distanceWord) in 4 weeks wins."
        }
    }

    /// "How a workouts duel works".
    static func heading(_ kind: ChallengeKind) -> String {
        switch kind {
        case .week: "How a workouts duel works"
        case .both: "How Week together works"
        case .duel: "How a lift duel works"
        case .league: "How a workouts race works"
        case .goal: "How workouts together works"
        case .miles: "How a \(ChallengeArrival.distanceWord) duel works"
        case .milesGoal: "How \(ChallengeArrival.distanceWord) together works"
        case .milesRace: "How a \(ChallengeArrival.distanceWord) race works"
        }
    }

    private static func seenKey(_ kind: ChallengeKind) -> String { "challenge.howItWorks.\(kind.rawValue)" }

    /// True until the lifter has seen how this kind works once.
    static func isNew(_ kind: ChallengeKind, defaults: UserDefaults = .standard) -> Bool {
        !defaults.bool(forKey: seenKey(kind))
    }

    static func markSeen(_ kind: ChallengeKind, defaults: UserDefaults = .standard) {
        defaults.set(true, forKey: seenKey(kind))
    }
}

extension ChallengeGuide {
    /// Three steps, each a verb first.
    static func steps(_ kind: ChallengeKind) -> [Step] {
        switch kind {
        case .week:
            [
                Step(title: "Each of you trains your own plan", detail: "A 3-day plan counts the same as a 5-day one"),
                Step(
                    title: "A planned day done earns points",
                    detail: "Do them all for Plan kept; extra days don’t count"),
                Step(title: "More points by Sunday wins", detail: "A tie is a tie"),
            ]
        case .both:
            [
                Step(title: "Each of you trains your own plan", detail: "A 3-day plan counts the same as a 5-day one"),
                Step(
                    title: "One check for the two of you", detail: "It lights once you’ve both done every planned day"),
                Step(title: "No winner", detail: "Each week you make it adds to your weeks together"),
            ]
        case .duel:
            [
                Step(title: "Train the lift as your plan says", detail: "Sets of 10 or fewer at RPE 8 or harder count"),
                Step(title: "Your est. max gain is measured", detail: "Against your own start, never their weight"),
                Step(title: "Paced by level", detail: "Each gain is set against the usual gain for your level"),
            ]
        case .league:
            [
                Step(
                    title: "Score points each week", detail: "For each planned day done; a deload week scores the same"),
                Step(title: "The week’s top scorer takes it", detail: "Places show only inside the race"),
                Step(title: "After 12 weeks, a champion", detail: "Most points over your best 10 weeks"),
            ]
        case .goal:
            [
                Step(
                    title: "Everyone’s plan adds up to one target", detail: "Each person’s planned days for the month"),
                Step(title: "Each planned day anyone trains counts", detail: "Days past a plan don’t"),
                Step(title: "Reach it together", detail: "No winner; everyone gets Goal reached"),
            ]
        case .miles:
            [
                Step(title: "Every run counts", detail: "Runs you track and runs from Apple Health"),
                Step(title: "The farther total by Sunday wins", detail: "Distance only, at any pace"),
                Step(title: "Even it out", detail: "Judges each runner by their own usual week"),
            ]
        case .milesGoal:
            [
                Step(title: "Pick a distance for the month", detail: "Everyone’s runs add up"),
                Step(title: "Every run moves the bar", detail: "Logged or from Apple Health"),
                Step(title: "Reach it together", detail: "Nobody is ranked"),
            ]
        case .milesRace:
            [
                Step(title: "Every run counts", detail: "Runs you track and runs from Apple Health"),
                Step(title: "The week’s farthest runner takes it", detail: "Last week’s top three show on Monday"),
                Step(
                    title: "Most \(ChallengeArrival.distanceWord) in 4 weeks wins",
                    detail: "Distance only, at any pace"),
            ]
        }
    }
}
