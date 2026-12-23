import Contracts
import Foundation
import SwiftData

extension DemoSeed {
    /// The friends as sync would have stored them: everyone and every
    /// challenge, or one friend and nothing running. Other lifters have no friends.
    static func addFriends(for scenario: Scenario, in context: ModelContext, at now: Date) {
        guard [.friends, .firstFriend].contains(scenario) else { return }
        var newest = WorkoutQuery.completed()
        newest.fetchLimit = 1
        let demo = DemoFriends(now: now, lastWorkout: (try? context.fetch(newest))?.first?.id)
        let state = FriendsState(at: now)
        context.insert(state)
        guard scenario == .friends else {
            if let tab = demo.firstFriendTab { state.apply(tab, at: now) }
            return
        }
        if let tab = demo.tab { state.apply(tab, at: now) }
        if let challenges = demo.challenges { state.apply(challenges) }
        if let clubs = demo.clubs { state.apply(clubs) }
        if let runs = demo.runs { state.apply(runs) }
        state.apply(demo.lastMonth)
        if let page = demo.rileyPage { context.insert(FriendPageState(page, at: now)) }
    }
}
