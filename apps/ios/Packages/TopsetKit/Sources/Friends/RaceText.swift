import Contracts
import Foundation
import Store

/// What challenges say, apart from the views so each line is tested.
enum RaceText {
    /// "Workouts", "One lift", "Walks and runs", "All cardio".
    static func name(_ kind: Race.Kind) -> String {
        switch kind {
        case .workouts: String(localized: "Workouts")
        case .lift: String(localized: "One lift")
        case .distance: String(localized: "Walks and runs")
        case .minutes: String(localized: "All cardio")
        }
    }

    /// What it is on: the lift by its own name, "Bench Press", or the kind's.
    static func name(_ race: Race) -> String {
        race.kind == .lift ? race.exerciseID.map { Catalog.name($0) } ?? name(race.kind) : name(race.kind)
    }

    /// "Highest climb wins", "Biggest gain wins", "Furthest wins", "Most minutes wins".
    static func rule(_ kind: Race.Kind) -> String {
        switch kind {
        case .workouts: String(localized: "Highest climb wins")
        case .lift: String(localized: "Biggest gain wins")
        case .distance: String(localized: "Furthest wins")
        case .minutes: String(localized: "Most minutes wins")
        }
    }

    // MARK: Who is winning

    private enum Lead { case me, friend, level }

    private static func lead(_ race: Race) -> Lead {
        let (mine, theirs): (Double, Double) =
            switch race.kind {
            case .workouts: (race.me.share, race.friend.share)
            // To the tenth, as both are written.
            case .lift: ((race.me.gain * 10).rounded(), (race.friend.gain * 10).rounded())
            case .distance: (FriendsText.gap(race.me.metres, past: race.friend.metres), 0)
            case .minutes: (race.me.along(race.kind), race.friend.along(race.kind))
            }
        return abs(mine - theirs) < 0.001 ? .level : mine > theirs ? .me : .friend
    }

    private static func apart(_ race: Race) -> String { apart(race.me, race.friend, kind: race.kind) }

    /// "1.3 mi" or "25 min" between the two, for a challenge on cardio.
    static func apart(_ me: Race.Side, _ friend: Race.Side, kind: Race.Kind) -> String {
        kind == .minutes
            ? FriendsText.minutes(abs(me.minutes - friend.minutes))
            : FriendsText.distance(abs(FriendsText.gap(me.metres, past: friend.metres)), tenths: true)
    }

    /// Cardio is said by how much; a climb or a gain only by who is ahead.
    private static func saysHowMuch(_ race: Race) -> Bool { Race.Kind.cardio.contains(race.kind) }

    /// On its own page, which names the friend already: "You’re ahead", "Riley is ahead", "You’re 1.3 mi behind".
    /// With several friends, the lifter's place: "You’re 2nd of 4".
    static func standing(_ race: Race) -> String {
        guard race.more.isEmpty else { return place(race) }
        return switch lead(race) {
        case .level: level(race)
        case .me:
            saysHowMuch(race)
                ? String(localized: "You’re \(apart(race)) ahead") : String(localized: "You’re ahead")
        case .friend:
            saysHowMuch(race)
                ? String(localized: "You’re \(apart(race)) behind")
                : String(localized: "\(race.friend.firstName) is ahead")
        }
    }

    /// On a card, where it stands alone: "You’re ahead of Riley", "1.3 mi behind Maya", "You’re level with Jo".
    static func against(_ race: Race) -> String {
        guard race.more.isEmpty else { return place(race) }
        let name = race.friend.firstName
        switch lead(race) {
        case .level:
            return race.kind == .workouts && race.me.share == 1
                ? String(localized: "You and \(name) reached the top") : String(localized: "You’re level with \(name)")
        case .me:
            return saysHowMuch(race)
                ? String(localized: "\(apart(race)) ahead of \(name)") : String(localized: "You’re ahead of \(name)")
        case .friend:
            return saysHowMuch(race)
                ? String(localized: "\(apart(race)) behind \(name)") : String(localized: "\(name) is ahead of you")
        }
    }

    private static func level(_ race: Race) -> String {
        race.kind == .workouts && race.me.share == 1
            ? String(localized: "You both reached the top") : String(localized: "You’re level")
    }

    // MARK: Its page, card and invite

    /// Its page leads with who is winning, or with whose answer it waits for.
    static func headline(_ race: Race) -> String {
        switch race.stage {
        case .on: standing(race)
        case .sent: String(localized: "Waiting for \(who(race.others))")
        case .asked: String(localized: "\(race.friend.firstName) challenged \(asked(race))")
        }
    }

    /// A card's bold line, with the friend's name or the lifter's place in it.
    static func title(_ race: Race, today: String) -> String {
        guard race.stage == .on else { return headline(race) }
        return race.from > today ? youAnd(race) : against(race)
    }

    /// Under it: "Workouts · 3 days left", or with several friends, whose names the line above
    /// leaves out, "Workouts with Maya, Riley, and Jo · 3 days left".
    static func detail(_ race: Race, today: String) -> String {
        let named = race.more.isEmpty || race.stage != .on || race.from > today
        let what = named ? name(race) : String(localized: "\(name(race)) with \(who(race.others))")
        return "\(what) · \(timing(race, today: today))"
    }

    /// "Starts Monday", "3 days left", "Ends today".
    static func timing(_ race: Race, today: String) -> String {
        ChallengeText.timing(startsOn: race.from, endsOn: race.to, today: today)
    }

    // MARK: What each has done

    /// The big figure beside a face: "31 of 52", "+3.2%", "6.4 mi", "95 min".
    static func figure(_ side: Race.Side, kind: Race.Kind) -> String {
        switch kind {
        case .workouts:
            side.sets.map { String(localized: "\($0.done) of \($0.planned)") }
                ?? String(localized: "\(side.done) of \(side.planned)")
        case .lift: gain(side.gain)
        case .distance: FriendsText.distance(side.metres, tenths: true)
        case .minutes: FriendsText.minutes(side.minutes)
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

    /// What is left of the lifter's own climb: "21 sets to the top"; nil at the top.
    static func left(_ side: Race.Side) -> String? {
        if let sets = side.sets {
            let left = sets.planned - sets.done
            return left <= 0
                ? nil : left == 1 ? String(localized: "1 set to the top") : String(localized: "\(left) sets to the top")
        }
        let left = side.planned - side.done
        return left <= 0
            ? nil
            : left == 1 ? String(localized: "1 workout to the top") : String(localized: "\(left) workouts to the top")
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
