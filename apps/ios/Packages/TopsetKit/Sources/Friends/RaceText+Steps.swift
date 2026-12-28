import Contracts
import Foundation
import Store
import Training

/// How each challenge goes, for someone who has never done one: three steps,
/// the last of them how it is won. A new challenge and a friend's invite read the same.
extension RaceText {
    static func steps(_ kind: Race.Kind, aim: RaceAim, isGroup: Bool) -> [String] {
        kind.isFeat
            ? featSteps(kind, aim: aim, isGroup: isGroup)
            : kind.isGame ? gameSteps(kind, isGroup: isGroup) : raceSteps(kind, aim: aim)
    }

    private static func featSteps(_ kind: Race.Kind, aim: RaceAim, isGroup: Bool) -> [String] {
        switch kind {
        case .pushUps:
            [
                String(localized: "Do push-ups whenever you like."),
                String(localized: "Tap Add after each set."),
                String(localized: "First to \(aim.target ?? 0) wins."),
            ]
        case .mostReps:
            [
                loading(aim),
                String(localized: "One set, as many reps as you can."),
                String(localized: "Most reps in a set wins."),
            ]
        case .deck:
            [
                String(localized: "Turn over a card and do what it says."),
                isGroup
                    ? String(localized: "You all get the same deck.")
                    : String(localized: "You both get the same deck."),
                String(localized: "Fastest through the deck wins."),
            ]
        case .hang:
            [
                String(localized: "Grab a bar and tap Hang now."),
                String(localized: "Hold on. Go again whenever you like."),
                String(localized: "Longest hang wins."),
            ]
        case .mile:
            [
                DistanceUnit.long.symbol() == .miles
                    ? String(localized: "Track a run of a mile or more.")
                    : String(localized: "Track a run of 1.6 km, a mile, or more."),
                String(localized: "Only your fastest mile counts."),
                String(localized: "Fastest mile wins."),
            ]
        default:
            [
                String(localized: "Walk or run, and track it."),
                String(localized: "All of it adds up."),
                String(localized: "\(FeatText.name(.firstMiles, aim: aim)) wins."),
            ]
        }
    }

    /// "Load 135 lb for Bench Press and have a spotter."
    private static func loading(_ aim: RaceAim) -> String {
        let lift = Catalog.name(aim.exerciseID ?? "")
        let load = RaceAim.load(aim.loadLb ?? 0)
        return switch aim.exerciseID {
        case "barbell-bench-press": String(localized: "Load \(load) for \(lift) and have a spotter.")
        case "back-squat", "front-squat": String(localized: "Load \(load) for \(lift) and set the safety bars.")
        default: String(localized: "Load \(load) for \(lift).")
        }
    }

    private static func raceSteps(_ kind: Race.Kind, aim: RaceAim) -> [String] {
        switch kind {
        case .workouts:
            [
                String(localized: "Do the workouts in your own program."),
                String(localized: "Each set you finish pulls the rope your way."),
                String(localized: "Whoever finishes more of their plan wins."),
            ]
        case .lift:
            [
                aim.exerciseID.map { String(localized: "Do \(Catalog.name($0)) in your workouts.") }
                    ?? String(localized: "Do the lift in your workouts."),
                String(localized: "Get stronger at it and your bar goes up."),
                String(localized: "Whoever improves the most wins."),
            ]
        case .distance:
            [
                String(localized: "Walk or run, and track it."),
                String(
                    localized:
                        "Every \(DistanceUnit.long.symbol() == .miles ? "mile" : "km") moves you along the trail."),
                String(localized: "Whoever goes furthest wins."),
            ]
        default:
            [
                String(localized: "Do any cardio: bike, row, swim, a class."),
                String(localized: "Every minute fills your lane."),
                String(localized: "Most minutes wins."),
            ]
        }
    }

    /// Which sets raise the bar: "Sets of 10 reps or fewer at RPE 8 or harder count."
    static var countingSets: String {
        EffortScale.current == .rpe
            ? String(localized: "Sets of 10 reps or fewer at RPE 8 or harder count.")
            : String(localized: "Sets of 10 reps or fewer that leave you 2 or fewer count.")
    }

    /// Where someone who hasn't done the lift hard in 12 weeks starts.
    static var newToLift: String {
        String(localized: "New to the lift? Your first workout with one sets your start.")
    }

    private static func gameSteps(_ kind: Race.Kind, isGroup: Bool) -> [String] {
        switch kind {
        case .match:
            [
                String(localized: "Take turns. One of you does a set, like 20 push-ups."),
                isGroup
                    ? String(localized: "The others do their share of it, or take a letter.")
                    : String(localized: "The other does their share of it, or takes a letter."),
                String(localized: "Spell LIFT and you’re out. Last one in wins."),
            ]
        case .relay:
            [
                String(localized: "Walk or run your part."),
                String(localized: "Then the next friend gets the baton."),
                isGroup
                    ? String(localized: "Reach the flag in time and you all win.")
                    : String(localized: "Reach the flag in time and you both win."),
            ]
        case .ball:
            [
                String(localized: "Work out, or do 20 min of cardio, to throw it."),
                String(localized: "Pick who gets it."),
                String(localized: "Whoever has it at the end loses."),
            ]
        case .bingo:
            [
                isGroup
                    ? String(localized: "You all get the same card.")
                    : String(localized: "You both get the same card."),
                String(localized: "Working out ticks squares off for you."),
                String(localized: "First to three in a row wins."),
            ]
        default:
            [
                String(localized: "Every workout, by anyone, lifts the sun."),
                String(localized: "It sinks a little every night."),
                isGroup
                    ? String(localized: "Still up on the last day? You all win.")
                    : String(localized: "Still up on the last day? You both win."),
            ]
        }
    }

    /// Under its name on a tile: what you do, in a few words.
    static func hint(_ kind: Race.Kind) -> String {
        switch kind {
        case .pushUps: String(localized: "A few at a time counts")
        case .mostReps: String(localized: "One set, as many as you can")
        case .deck: String(localized: "Do what each card says")
        case .hang: String(localized: "Hang from a bar")
        case .mile: String(localized: "Your best one counts")
        case .firstMiles: String(localized: "Walks and runs add up")
        case .workouts: String(localized: "Finish more of your plan")
        case .lift: String(localized: "Get stronger at one lift")
        case .match: String(localized: "Copy each other’s sets")
        case .distance: String(localized: "Go the furthest")
        case .minutes: String(localized: "Any kind, most minutes")
        case .relay: String(localized: "Each of you runs a part")
        case .ball: String(localized: "Work out to throw it")
        case .bingo: String(localized: "Work out to tick squares")
        case .sun: String(localized: "Win it together")
        }
    }

    // MARK: 1 v 1 or a group

    /// Under the faces of a new one, out of `all` their friends: "1 v 1 with Maya. Tap more for a group.", "Group of 4".
    static func whoIsIn(_ names: [String], of all: Int) -> String {
        guard let first = names.first else {
            return all > 1 ? String(localized: "Pick one friend or more") : String(localized: "Pick a friend")
        }
        guard names.count == 1 else { return String(localized: "Group of \(names.count + 1)") }
        return all > 1
            ? String(localized: "1 v 1 with \(first). Tap more for a group.") : String(localized: "1 v 1 with \(first)")
    }

    /// Under its name before it starts: "1 v 1 with Maya", "Group · You, Maya, and Riley".
    static func between(_ names: [String]) -> String {
        guard let first = names.first else { return String(localized: "Pick a friend") }
        guard names.count > 1 else { return String(localized: "1 v 1 with \(first)") }
        let you = String(localized: "You")
        let who =
            names.count > 3
            ? String(localized: "\(you) and \(names.count) friends") : ([you] + names).formatted(.list(type: .and))
        return String(localized: "Group · \(who)")
    }

    /// On a friend's invite: "1 v 1 · Ends Sunday", "Group of 4 · Starts Monday", "Group of 4 · 7 days".
    static func invited(_ race: Race, today: String) -> String {
        let size =
            race.several || !race.more.isEmpty
            ? String(localized: "Group of \(race.sides.count)") : String(localized: "1 v 1")
        if canMove(race, today: today) { return "\(size) · \(length(race))" }
        let when =
            race.from > today
            ? timing(race, today: today)
            : race.to <= today
                ? String(localized: "Ends today")
                : String(localized: "Ends \(ChallengeText.day(race.to, from: today))")
        return "\(size) · \(when)"
    }
}
