import Foundation

/// What an invite says: what it is on, until when and who is in it.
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
