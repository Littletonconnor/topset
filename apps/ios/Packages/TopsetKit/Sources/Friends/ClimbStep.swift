import Contracts
import Foundation

/// What one finished workout did to a climb: where the lifter was, and where they are now.
struct ClimbStep: Equatable {
    let before: Race
    let after: Race

    /// The workouts challenge that is on, closest first; nil with none, or for a workout that moved nobody.
    init?(_ challenges: ChallengesRecord, tab: FriendsTabRecord, own: OwnWeek, monday: String, today: String) {
        let week = FriendsWeek(tab: tab, own: own, monday: monday)
        let race = challenges.running.compactMap { Race($0, week: week, today: today) }
            .filter { $0.kind == .workouts && $0.from <= today && today <= $0.to }
            .min { $0.gap < $1.gap }
        guard let race else { return nil }
        after = race
        var start = race
        if let sets = race.me.sets {
            // From the phone's count, so sets past the plan don't pull the start down.
            let earlier = max(sets.done, own.sets) - own.newestSets
            start.me.sets = Race.Side.Sets(done: min(sets.done, max(0, earlier)), planned: sets.planned)
        } else {
            start.me.done = max(0, race.me.done - 1)
        }
        before = start
    }

    /// "You passed Riley", "You reached the top", or who is ahead.
    var title: String {
        if after.me.share == 1, before.me.share < 1 { return String(localized: "You reached the top") }
        if before.me.share <= before.friend.share, after.me.share > after.friend.share {
            return String(localized: "You passed \(after.friend.firstName)")
        }
        return RaceText.against(after)
    }

    /// "21 sets to the top · 3 days left".
    func detail(today: String) -> String {
        [RaceText.left(after.me), RaceText.timing(after, today: today)].compactMap { $0 }.joined(separator: " · ")
    }
}
