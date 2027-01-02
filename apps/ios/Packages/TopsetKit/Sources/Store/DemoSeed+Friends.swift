import Contracts
import Foundation
import SwiftData

extension DemoSeed {
    /// The friends as sync would have stored them: everyone and their
    /// races, or one friend and nothing running. Other lifters have no friends.
    static func addFriends(for scenario: Scenario, in context: ModelContext, at now: Date) {
        guard [.friends, .together, .fullBar, .games, .firstFriend].contains(scenario) else { return }
        if scenario == .together { trainThisWeek(in: context, at: now) }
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
            state.apply(demo.firstDayLeaderboard)
            // Friends since before weights went with every lift, so they are told first.
            state.apply(
                FriendSharingRecord(days: true, workouts: true, strength: true, weights: false, friendsOfFriends: .on))
            return
        }
        if var tab = demo.tab {
            if scenario == .together, let program = ProgramBook(context: context).activeProgram() {
                tab.together = demo.together(on: program)
            }
            state.apply(tab, at: now)
        }
        state.apply(
            FriendSharingRecord(
                days: true, workouts: true, strength: true, weights: true, friendsOfFriends: .on, listed: .on))
        state.apply(demo.people)
        if let challenges = scenario == .games ? demo.games : demo.challenges { state.apply(challenges) }
        state.apply(scenario == .games ? demo.automaticWon : demo.automatic)
        if let runs = demo.runs { state.apply(runs) }
        state.apply(demo.lastMonth)
        state.apply(demo.lastWeeksLeaderboard)
        state.apply(demo.leaderboard)
        state.apply(FriendLinkRecord(code: "DEM0SAM123", url: "https://mcp.gettopset.app/f/DEM0SAM123"))
        if let page = demo.rileyPage { context.insert(FriendPageState(page, at: now)) }
        if let lifts = demo.benchLifts { context.insert(FriendLiftsState(lifts, at: now)) }
    }

    /// The program's first two workouts of this week, none of them ahead of now.
    static func trainThisWeek(in context: ModelContext, at now: Date) {
        let monday = Calendar.iso.dateInterval(of: .weekOfYear, for: now)?.start ?? now
        let days = ProgramBook(context: context).activeProgram()?.current?.plan.days ?? []
        for (day, hours) in zip(days, [26.0, 2]) {
            train(day, with: WorkoutLog(context: context), at: max(monday, now.addingTimeInterval(-hours * 3600)))
        }
    }

    /// What a level compares, so the lifter stands on the rack with their friends.
    private static func addDetails(in context: ModelContext, at now: Date) {
        guard let athlete = Profile(context: context).current() else { return }
        athlete.sex = "male"
        athlete.birthYear = Calendar.iso.component(.year, from: now) - 31
        BodyLog(context: context).record(.bodyweightLb, value: 180, at: now, now: now)
    }
}
