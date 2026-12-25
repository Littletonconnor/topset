import Contracts
import Foundation

/// What one finished workout did to a tug of war: where the rope was, and where it is now.
struct RopeStep: Equatable {
    let before: Race
    let after: Race

    /// The tug of war that is on, closest first; nil with none, or for a workout that pulled nothing.
    init?(_ challenges: ChallengesRecord, tab: FriendsTabRecord, own: OwnWeek, monday: String, today: String) {
        let week = FriendsWeek(tab: tab, own: own, monday: monday)
        let race = challenges.running.compactMap { Race($0, week: week) }
            .filter { $0.kind == .workouts && $0.from <= today && today <= $0.to }
            .min { $0.gap < $1.gap }
        guard let race else { return nil }
        after = race
        var start = race
        if let sets = race.me.sets {
            // From the phone's count, so sets past the plan don't pull the start down.
            let counted = week.ownTotal(from: race.from, to: race.to)?.sets ?? 0
            let earlier = max(sets.done, counted) - own.newestSets
            start.me.sets = Race.Side.Sets(done: min(sets.done, max(0, earlier)), planned: sets.planned)
        } else {
            start.me.done = max(0, race.me.done - 1)
        }
        before = start
    }

    /// "You pulled ahead of Riley", "You finished your plan", or who is ahead.
    var title: String {
        if before.rope.mine.share <= before.rope.theirs.share, after.rope.mine.share > after.rope.theirs.share {
            return String(localized: "You pulled ahead of \(RaceText.who(after.rope.theirs))")
        }
        if after.me.share == 1, before.me.share < 1 { return String(localized: "You finished your plan") }
        return RaceText.standing(after)
    }

    /// "21 sets to go · 3 days left".
    func detail(today: String) -> String {
        [RaceText.left(after.me), RaceText.timing(after, today: today)].compactMap { $0 }.joined(separator: " · ")
    }
}
