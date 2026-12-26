import Contracts
import Foundation
import SwiftData

extension DemoSeed {
    /// The friends as sync would have stored them: everyone and their
    /// races, or one friend and nothing running. Other lifters have no friends.
    static func addFriends(for scenario: Scenario, in context: ModelContext, at now: Date) {
        guard [.friends, .fullBar, .games, .firstFriend].contains(scenario) else { return }
        var newest = WorkoutQuery.completed()
        newest.fetchLimit = 1
        let demo = DemoFriends(
            now: now, lastWorkout: Diagnostics.attempt { try context.fetch(newest) }?.first?.id,
            barIsFull: scenario == .fullBar)
        addDetails(in: context, at: now)
        let state = FriendsState(at: now)
        context.insert(state)
        guard scenario != .firstFriend else {
            if let tab = demo.firstFriendTab { state.apply(tab, at: now) }
            // Friends since before weights were shared from the start, so the question shows.
            state.apply(FriendSharingRecord(days: true, workouts: true, strength: true, weights: false))
            return
        }
        if let tab = demo.tab { state.apply(tab, at: now) }
        state.apply(FriendSharingRecord(days: true, workouts: true, strength: true, weights: true))
        if let challenges = scenario == .games ? demo.games : demo.challenges { state.apply(challenges) }
        if let runs = demo.runs { state.apply(runs) }
        state.apply(demo.lastMonth)
        state.apply(FriendLinkRecord(code: "DEM0SAM123", url: "https://mcp.gettopset.app/f/DEM0SAM123"))
        if let page = demo.rileyPage { context.insert(FriendPageState(page, at: now)) }
        if let lifts = demo.benchLifts { context.insert(FriendLiftsState(lifts, at: now)) }
    }

    /// What a level compares, so the lifter stands on the rack with their friends.
    private static func addDetails(in context: ModelContext, at now: Date) {
        guard let athlete = Profile(context: context).current() else { return }
        athlete.sex = "male"
        athlete.birthYear = Calendar.iso.component(.year, from: now) - 31
        BodyLog(context: context).record(.bodyweightLb, value: 180, at: now, now: now)
    }
}
