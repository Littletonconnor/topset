import Contracts
import Foundation
import Store

/// What challenges say, apart from the views so each line is tested.
enum RaceText {
    /// "Tug of war", "Raise the bar", "Pass the ball".
    static func name(_ kind: Race.Kind, aim: RaceAim = RaceAim()) -> String {
        switch kind {
        case .workouts: String(localized: "Tug of war")
        case .lift: String(localized: "Raise the bar")
        case .distance: String(localized: "Walks and runs")
        case .minutes: String(localized: "All cardio")
        case .ball: ChallengeText.game(.ball)
        case .bingo: ChallengeText.game(.bingo)
        case .sun: ChallengeText.game(.sun)
        case .relay: ChallengeText.game(.relay)
        case .match: ChallengeText.game(.match)
        case .pushUps, .mostReps, .deck, .hang, .mile, .firstMiles: FeatText.name(kind, aim: aim)
        }
    }

    /// What it is on: the lift by its own name, "Bench Press", or the kind's.
    static func name(_ race: Race) -> String {
        race.kind == .lift
            ? race.exerciseID.map { Catalog.name($0) } ?? name(race.kind) : name(race.kind, aim: race.game.aim)
    }

    /// "Most of your plan wins", "Biggest gain wins", "Furthest wins", "Most minutes wins".
    static func rule(_ kind: Race.Kind) -> String {
        switch kind {
        case .workouts: String(localized: "Most of your plan wins")
        case .lift: String(localized: "Biggest gain wins")
        case .distance: String(localized: "Furthest wins")
        case .minutes: String(localized: "Most minutes wins")
        case .ball: String(localized: "Don’t be left holding it")
        case .bingo: String(localized: "Three in a row wins")
        case .sun: String(localized: "Everyone wins, or no one")
        case .relay: String(localized: "Finish it together")
        case .match: String(localized: "Copy it, or take a letter")
        case .pushUps, .mostReps, .deck, .hang, .mile, .firstMiles: FeatText.rule(kind)
        }
    }

    // MARK: Who is winning

    private enum Lead { case me, friend, level }

    private static func lead(_ race: Race) -> Lead {
        let (mine, theirs): (Double, Double) =
            switch race.kind {
            case .workouts: (race.rope.mine.share, race.rope.theirs.share)
            // To the tenth, as both are written.
            case .lift: ((race.me.gain * 10).rounded(), (race.friend.gain * 10).rounded())
            case .distance: (FriendsText.gap(race.me.along, past: race.friend.along), 0)
            case .minutes: (Double(race.me.minutes), Double(race.friend.minutes))
            default: (0, 0)
            }
        return abs(mine - theirs) < 0.001 ? .level : mine > theirs ? .me : .friend
    }

    /// "1.3 mi" or "25 min" between the two, for a challenge on cardio.
    static func apart(_ me: Race.Side, _ friend: Race.Side, kind: Race.Kind) -> String {
        kind == .minutes
            ? FriendsText.minutes(abs(me.minutes - friend.minutes))
            : FriendsText.distance(abs(FriendsText.gap(me.along, past: friend.along)), tenths: true)
    }

    /// "You’re pulling ahead", "Riley’s bar is higher", "You’re 1.3 mi behind", "You’re tied". With
    /// several friends, whose side pulls ahead or the lifter's place: "You’re 2nd of 4".
    static func standing(_ race: Race) -> String {
        guard !race.kind.isGame else { return GameText.headline(race) }
        guard !race.kind.isFeat else { return FeatText.headline(race) }
        guard race.more.isEmpty || race.hasTeams else { return place(race) }
        return switch lead(race) {
        case .level: level(race)
        case .me: ahead(race)
        case .friend: behind(race)
        }
    }

    private static func ahead(_ race: Race) -> String {
        switch race.kind {
        case .workouts: String(localized: "You’re pulling ahead")
        case .lift: String(localized: "Your bar’s higher")
        default: String(localized: "You’re \(apart(race.me, race.friend, kind: race.kind)) ahead")
        }
    }

    private static func behind(_ race: Race) -> String {
        switch race.kind {
        case .workouts:
            race.hasTeams
                ? String(localized: "They’re pulling ahead")
                : String(localized: "\(race.friend.firstName)’s pulling ahead")
        case .lift: String(localized: "\(race.friend.firstName)’s bar is higher")
        default: String(localized: "You’re \(apart(race.me, race.friend, kind: race.kind)) behind")
        }
    }

    private static func level(_ race: Race) -> String {
        guard race.kind == .workouts, race.sides.allSatisfy({ $0.share == 1 }) else {
            return String(localized: "You’re tied")
        }
        return race.hasTeams
            ? String(localized: "You all finished your plans") : String(localized: "You both finished your plans")
    }

    // MARK: Its page, card and invite

    /// Who is winning, or whose answer it waits for.
    static func headline(_ race: Race) -> String {
        switch race.stage {
        case .on: standing(race)
        case .sent: waitingFor(race)
        case .asked: String(localized: "\(race.friend.firstName) challenged \(asked(race))")
        }
    }

    /// The bold line on its card and its page; before the first day, who is in it, and after the last, that who
    /// won is still to come.
    static func title(_ race: Race, today: String) -> String {
        if race.isOver(on: today) { return String(localized: "Result on its way") }
        return race.stage == .on && race.from > today ? youAnd(race) : headline(race)
    }

    /// Beside it: "Tug of war with Riley · 3 days left", or "Tug of war · Starts once everyone answers"
    /// when the title names people already.
    static func detail(_ race: Race, today: String) -> String {
        let named = race.stage != .on || race.from > today
        let what = named ? name(race) : String(localized: "\(name(race)) with \(who(race.others))")
        return "\(what) · \(timing(race, today: today))"
    }

    /// "Starts Monday", "3 days left", "Ends today", or "Starts once everyone answers".
    static func timing(_ race: Race, today: String) -> String {
        if race.stage != .on, race.from <= today { return startsOnce(race) }
        return ChallengeText.timing(startsOn: race.from, endsOn: race.to, today: today)
    }

    // MARK: What each has done

    /// The big figure beside a face: "31 of 52", "+3.2%", "6.4 mi", "95 min".
    static func figure(_ side: Race.Side, kind: Race.Kind) -> String {
        switch kind {
        case .workouts:
            side.sets.map { String(localized: "\($0.done) of \($0.planned)") }
                ?? String(localized: "\(side.done) of \(side.planned)")
        case .lift: gain(side.gain)
        case .distance: FriendsText.distance(side.along, tenths: true)
        case .minutes: FriendsText.minutes(side.minutes)
        case .ball, .bingo, .sun, .relay, .match: GameText.figure(side, kind: kind)
        case .pushUps, .mostReps, .deck, .hang, .mile, .firstMiles: FeatText.figure(side, kind: kind)
        }
    }

    /// "+3.2%", "0%" at the start, "−1.4%" for one that slipped.
    static func gain(_ percent: Double) -> String {
        let text = ChallengeText.tenth(abs(percent))
        return text == "0" ? "0%" : "\(percent < 0 ? "−" : "+")\(text)%"
    }

    /// Under the figure: "Your sets", "Riley’s workouts", "You", "Riley".
    static func owner(_ side: Race.Side, kind: Race.Kind) -> String {
        guard kind == .workouts else { return side.me ? String(localized: "You") : side.firstName }
        if side.me { return side.sets == nil ? String(localized: "Your workouts") : String(localized: "Your sets") }
        return side.sets == nil
            ? String(localized: "\(side.firstName)’s workouts") : String(localized: "\(side.firstName)’s sets")
    }

    /// What is left of the lifter's own plan: "21 sets to go"; nil when it is done.
    static func left(_ side: Race.Side) -> String? {
        if let sets = side.sets {
            let left = sets.planned - sets.done
            return left <= 0
                ? nil : left == 1 ? String(localized: "1 set to go") : String(localized: "\(left) sets to go")
        }
        let left = side.planned - side.done
        return left <= 0
            ? nil : left == 1 ? String(localized: "1 workout to go") : String(localized: "\(left) workouts to go")
    }

    /// What to tell the lifter when a start or an answer didn't go through; nil when it did.
    static func refusal(_ answer: SyncService.ChallengeAnswer) -> String? {
        switch answer {
        case .done: nil
        case .refused(let why): why
        case .needsAccount: String(localized: "Sign in to challenge friends.")
        case .offline: String(localized: "Connect to the internet and try again.")
        }
    }
}
