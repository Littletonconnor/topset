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

    /// Where the lifter stands: "One each to a full bar", "Riley is ahead", "You’re 1.3 mi behind".
    static func standing(_ race: Race) -> String {
        let (me, friend) = (race.me, race.friend)
        switch race.kind {
        case .workouts:
            let left = (me.planned - me.done, friend.planned - friend.done)
            if left == (0, 0) { return String(localized: "Both bars are full") }
            if left.0 == left.1 {
                return left.0 == 1
                    ? String(localized: "One each to a full bar") : String(localized: "\(left.0) each to a full bar")
            }
            if left.0 == 0 { return String(localized: "Your bar is full") }
            if me.share == friend.share { return String(localized: "You’re level") }
            return me.share > friend.share
                ? String(localized: "You’re ahead") : String(localized: "\(friend.firstName) is ahead")
        case .distance:
            let gap = FriendsText.distance(abs(me.metres - friend.metres))
            if gap == FriendsText.distance(0) { return String(localized: "You’re level") }
            return me.metres > friend.metres
                ? String(localized: "You’re \(gap) ahead") : String(localized: "You’re \(gap) behind")
        }
    }

    /// "Starts Monday", "3 days left", "Ends today".
    static func timing(_ race: Race, today: String) -> String {
        ChallengeText.timing(startsOn: race.from, endsOn: race.to, today: today)
    }

    /// Under an invite: "Fullest bar by Sunday. One each to a full bar."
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

    /// A race's row: "One each to a full bar · 3 days left", "Waiting for Jo".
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
