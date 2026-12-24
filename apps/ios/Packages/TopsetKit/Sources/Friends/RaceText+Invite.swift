import Foundation

/// What an invite says: what it is on, until when and what wins it.
extension RaceText {
    /// In an invite's row: "Walks and runs, by Sunday", "Bench Press, for 4 weeks".
    static func terms(_ race: Race, today: String) -> String {
        let what = name(race)
        if race.kind == .lift { return String(localized: "\(what), for \(weeks(race)) weeks") }
        return race.from > today
            ? String(localized: "\(what), next week") : String(localized: "\(what), by Sunday")
    }

    static func weeks(_ race: Race) -> Int { (ChallengeText.days(from: race.from, to: race.to) + 1) / 7 }

    /// In the invite itself: "Highest climb by Sunday, each on your own plan. You’re level."
    static func invite(_ race: Race, today: String) -> String {
        let what: String
        switch (race.kind, race.from > today) {
        case (.workouts, false): what = String(localized: "Highest climb by Sunday, each on your own plan.")
        case (.distance, false): what = String(localized: "Furthest by Sunday, walks and runs.")
        case (.minutes, false): what = String(localized: "Most minutes of cardio by Sunday, any kind.")
        case (.workouts, true): what = String(localized: "Highest climb next week, each on your own plan.")
        case (.distance, true): what = String(localized: "Furthest next week, walks and runs.")
        case (.minutes, true): what = String(localized: "Most minutes of cardio next week, any kind.")
        case (.lift, _):
            return String(
                localized:
                    "Biggest gain on \(name(race)) in \(weeks(race)) weeks. It counts in percent, so your weights stay yours."
            )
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
