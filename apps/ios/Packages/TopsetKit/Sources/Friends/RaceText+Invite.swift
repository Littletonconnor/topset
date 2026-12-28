import Foundation

/// What an invite says: what it is on, until when and who is in it.
extension RaceText {
    /// In an invite's row: "Walks and runs, by Sunday", "Bench Press, from Jan 4 to Jan 31".
    static func terms(_ race: Race, today: String) -> String {
        String(localized: "\(name(race)), \(when(race, today: today))")
    }

    /// "by Sunday", "by Jan 22", "today" on its last day, or "from Jan 4 to Jan 10" before it starts.
    /// While someone else could still move its end, "for 7 days".
    static func when(_ race: Race, today: String) -> String {
        if canMove(race, today: today) { return String(localized: "for \(length(race))") }
        guard race.from > today else {
            return race.to <= today
                ? String(localized: "today") : String(localized: "by \(ChallengeText.day(race.to, from: today))")
        }
        return race.from == race.to
            ? String(localized: "on \(ChallengeText.day(race.from, from: today))")
            : String(localized: "from \(ChallengeText.day(race.from)) to \(ChallengeText.day(race.to))")
    }

    /// Beside each name in an invite with several friends: "Started it", "In", "Hasn’t answered".
    static func answer(_ side: Race.Side, in race: Race) -> String {
        if !side.isIn { return String(localized: "Hasn’t answered") }
        return race.stage == .asked && side.id == race.friend.id
            ? String(localized: "Started it") : String(localized: "In")
    }

    /// Everyone in one that waits, with their answer: whom it waits for, then whoever is in. An
    /// invite has whoever asked first, and leaves the lifter out, whose answer is the buttons under it.
    static func answers(_ race: Race) -> [RacePeople.Row] {
        let isAsked = race.stage == .asked
        let people = isAsked ? race.others : race.sides
        return (people.filter { $0.isIn == isAsked } + people.filter { $0.isIn != isAsked })
            .map { RacePeople.Row(side: $0, detail: answer($0, in: race)) }
    }

    // MARK: When it starts

    /// "Waiting for Zia and Justin": only whoever hasn't answered.
    static func waitingFor(_ race: Race) -> String {
        let owing = race.others.filter { !$0.isIn }
        return String(localized: "Waiting for \(who(owing.isEmpty ? race.others : owing))")
    }

    /// Beside its name while it waits: "Starts once everyone answers", "Starts once they answer".
    static func startsOnce(_ race: Race) -> String {
        race.more.isEmpty
            ? String(localized: "Starts once they answer") : String(localized: "Starts once everyone answers")
    }

    /// When one that waits begins, and for how long: "Starts the day everyone has answered, or Wednesday
    /// with whoever’s in, and runs for 7 days."
    static func start(_ race: Race, today: String) -> String {
        guard !race.more.isEmpty else { return startWithOne(race, today: today) }
        guard let last = race.answerBy else { return "\(startsOnce(race))." }
        let day = last <= today ? String(localized: "today") : ChallengeText.day(last, from: today)
        if race.from > today {
            let from = ChallengeText.day(race.from, from: today)
            return race.from > last
                ? String(localized: "Starts \(from) with everyone who says yes by \(day).")
                : String(localized: "Starts \(from), or once everyone has answered if that’s later.")
        }
        if race.from < today {
            let since = ChallengeText.day(race.from)
            return String(
                localized:
                    "Starts once everyone has answered, or \(day) with whoever’s in. Training since \(since) counts.")
        }
        return String(
            localized:
                "Starts the day everyone has answered, or \(day) with whoever’s in, and runs for \(length(race)).")
    }

    private static func startWithOne(_ race: Race, today: String) -> String {
        let name = race.friend.firstName
        if race.from > today {
            return String(localized: "Starts \(ChallengeText.day(race.from, from: today)) if \(name) says yes.")
        }
        return race.from < today
            ? String(
                localized: "Starts once \(name) says yes. Training since \(ChallengeText.day(race.from)) counts.")
            : String(localized: "Starts the day \(name) says yes, and runs for \(length(race)).")
    }

    /// Whether it starts on the day of the last answer, and the lifter's own isn't the last: its end isn't known yet.
    static func canMove(_ race: Race, today: String) -> Bool {
        race.stage != .on && race.from == today && race.others.contains { !$0.isIn }
    }

    /// "7 days", "1 day".
    static func length(_ race: Race) -> String {
        let days = ChallengeText.days(from: race.from, to: race.to) + 1
        return days == 1 ? String(localized: "1 day") : String(localized: "\(days) days")
    }
}
