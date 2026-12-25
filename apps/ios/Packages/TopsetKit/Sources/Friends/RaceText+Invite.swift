import Foundation

/// What an invite says: what it is on, until when and what wins it.
extension RaceText {
    /// In an invite's row: "Walks and runs, by Sunday", "Bench Press, from Jan 4 to Jan 31".
    static func terms(_ race: Race, today: String) -> String {
        String(localized: "\(name(race)), \(when(race, today: today))")
    }

    /// "by Sunday", "by Jan 22", "today" on its last day, or "from Jan 4 to Jan 10" before it starts.
    static func when(_ race: Race, today: String) -> String {
        guard race.from > today else {
            return race.to <= today
                ? String(localized: "today") : String(localized: "by \(ChallengeText.day(race.to, from: today))")
        }
        return race.from == race.to
            ? String(localized: "on \(ChallengeText.day(race.from, from: today))")
            : String(localized: "from \(ChallengeText.day(race.from)) to \(ChallengeText.day(race.to))")
    }

    /// In the invite itself: "Whoever does more of their own plan by Sunday wins. You’re level."
    static func invite(_ race: Race, today: String) -> String {
        guard !race.kind.isGame else {
            return race.more.isEmpty ? GameText.how(race) : "\(GameText.how(race)) \(joining(race))"
        }
        let days = when(race, today: today)
        let what: String
        switch race.kind {
        case .workouts:
            what =
                race.hasTeams
                ? String(localized: "Two sides. The one that does more of its plans \(days) wins.")
                : String(localized: "Whoever does more of their own plan \(days) wins.")
        case .distance: what = String(localized: "Furthest \(days), walks and runs.")
        case .ball, .bingo, .sun, .relay, .match: what = GameText.how(race)
        case .minutes: what = String(localized: "Most minutes of cardio \(days), any kind.")
        case .lift:
            return String(
                localized:
                    "Biggest gain on \(name(race)) \(days). It counts in percent, so your weights stay yours.")
        }
        guard race.more.isEmpty else { return "\(what) \(joining(race))" }
        return race.from > today ? what : "\(what) \(standing(race))."
    }

    /// When one with several friends starts, for someone who hasn't answered.
    private static func joining(_ race: Race) -> String {
        race.more.contains(where: \.isIn)
            ? String(localized: "It’s already on.") : String(localized: "It starts with the first yes.")
    }

    /// Beside each name in an invite with several friends: "Started it", "Is in", "Hasn’t answered".
    static func answer(_ side: Race.Side, in race: Race) -> String {
        if !side.isIn { return String(localized: "Hasn’t answered") }
        return race.stage == .asked && side.id == race.friend.id
            ? String(localized: "Started it") : String(localized: "Is in")
    }

    /// Each friend in one that hasn't started for the lifter, with their answer.
    static func answers(_ race: Race) -> [RacePeople.Row] {
        race.others.map { RacePeople.Row(side: $0, detail: answer($0, in: race)) }
    }
}
