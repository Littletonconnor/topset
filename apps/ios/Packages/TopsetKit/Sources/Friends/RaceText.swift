import Contracts
import Foundation
import Store

/// What races say, apart from the views so each line is tested.
enum RaceText {
    /// "Workouts", "Walks and runs".
    static func name(_ kind: Race.Kind) -> String {
        kind == .workouts ? String(localized: "Workouts") : String(localized: "Walks and runs")
    }

    /// "Fullest bar wins", "Furthest wins".
    static func rule(_ kind: Race.Kind) -> String {
        kind == .workouts ? String(localized: "Fullest bar wins") : String(localized: "Furthest wins")
    }

    /// Where the lifter stands: "Riley is ahead, 3 of 4 to your 2 of 3", "You’re level", "You’re 1.3 mi behind".
    /// The fuller bar leads, so what each has left never stands in for who is winning.
    static func standing(_ race: Race) -> String {
        let (me, friend) = (race.me, race.friend)
        switch race.kind {
        case .workouts:
            if me.share == friend.share {
                return me.share == 1 ? String(localized: "Both bars are full") : String(localized: "You’re level")
            }
            let (mine, theirs) = (count(me), count(friend))
            return me.share > friend.share
                ? String(localized: "You’re ahead, \(mine) to \(friend.firstName)’s \(theirs)")
                : String(localized: "\(friend.firstName) is ahead, \(theirs) to your \(mine)")
        case .distance:
            let gap = FriendsText.distance(abs(me.metres - friend.metres))
            if gap == FriendsText.distance(0) { return String(localized: "You’re level") }
            return me.metres > friend.metres
                ? String(localized: "You’re \(gap) ahead") : String(localized: "You’re \(gap) behind")
        }
    }

    /// "3 of 4".
    private static func count(_ side: Race.Side) -> String { String(localized: "\(side.done) of \(side.planned)") }

    /// A race's page leads with who is winning, or with whose answer it waits for.
    static func headline(_ race: Race) -> String {
        switch race.stage {
        case .on: standing(race)
        case .sent: String(localized: "Waiting for \(race.friend.firstName)")
        case .asked: String(localized: "\(race.friend.firstName) wants to race")
        }
    }

    /// "Starts Monday", "3 days left", "Ends today".
    static func timing(_ race: Race, today: String) -> String {
        ChallengeText.timing(startsOn: race.from, endsOn: race.to, today: today)
    }

    /// Under an invite: "Fullest bar by Sunday, each on your own plan. You’re level."
    static func invite(_ race: Race, today: String) -> String {
        let what: String
        switch (race.kind, race.from > today) {
        case (.workouts, false): what = String(localized: "Fullest bar by Sunday, each on your own plan.")
        case (.distance, false): what = String(localized: "Furthest by Sunday, walks and runs.")
        case (.workouts, true): what = String(localized: "Fullest bar next week, each on your own plan.")
        case (.distance, true): what = String(localized: "Furthest next week, walks and runs.")
        }
        return race.from > today ? what : "\(what) \(standing(race))."
    }

    /// A race's row: "You’re level · 3 days left", "Waiting for Jo".
    static func detail(_ race: Race, today: String) -> String {
        guard race.stage == .on else { return String(localized: "Waiting for \(race.friend.firstName)") }
        let time = timing(race, today: today)
        return race.from > today ? time : "\(standing(race)) · \(time)"
    }

    /// What to tell the lifter when a start or an answer didn't go through; nil when it did.
    static func refusal(_ answer: SyncService.ChallengeAnswer) -> String? {
        switch answer {
        case .done: nil
        case .refused(let why): why
        case .needsAccount: String(localized: "Sign in to race friends.")
        case .offline: String(localized: "Connect to the internet and try again.")
        }
    }
}
