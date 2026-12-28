import DesignSystem
import Foundation
import Friends
import History
import Home
import Logging
import Programs
import Settings
import Store
import SwiftUI

/// The four tabs' screens, each built again only when its own inputs change (`SteadyTab`).
extension AppTabs {
    private var inputs: TabInputs { TabInputs(now: now, athleteID: athlete.id, reduceMotion: reduceMotion) }

    var homeTab: SteadyTab<some View> {
        SteadyTab(inputs: inputs) { [inputs] in
            HomeScreen(
                now: inputs.now,
                restoredSoFar: sync.restoredSoFar, needsSignIn: sync.needsSignIn,
                friends: { AnyView(friendsSection) },
                waitingFriends: { list in AnyView(FriendsWaiting(sync: sync, list: list)) },
                onRoute: { openFromHome($0) }
            )
            .pageWidth()
        }
    }

    private var friendsSection: FriendsHomeSection {
        FriendsHomeSection(
            sync: sync, onSignIn: { sheet = .signIn }, onTrackRun: { open(ProgramsRoute.trackRun) },
            onStartWorkout: { open(HomeRoute.startWorkout) }, onStartDay: { open(ProgramsRoute.startDay($0)) })
    }

    private var togetherPage: TogetherScreen {
        TogetherScreen(sync: sync) { open(ProgramsRoute.startDay($0)) }
    }

    /// A friend's lift, which is laid out as the lifter's own is in History.
    static let friendLiftLink = FriendLiftLink {
        AnyView(FriendLiftScreen(exerciseID: $0.exerciseID, friendID: $0.friendID))
    }

    var programsTab: SteadyTab<some View> {
        var inputs = inputs
        inputs.programStart = programStart?.id
        inputs.programWeek = programWeek
        return SteadyTab(inputs: inputs) {
            ProgramsScreen(
                newProgram: $programStart, openWeek: $programWeek, together: { AnyView(togetherPage) }, onRoute: open
            )
            .pageWidth()
        }
    }

    var historyTab: SteadyTab<some View> {
        var inputs = inputs
        inputs.bottomTaken = accessoryBar.isShown
        inputs.calendarAsked = calendarAsked
        inputs.added = added?.batchID
        return SteadyTab(inputs: inputs) { [inputs] in
            HistoryScreen(
                onStart: { open(HomeRoute.startWorkout) }, onImport: { sheet = .importHistory },
                added: $added,
                calendarAsked: $calendarAsked, bottomTaken: inputs.bottomTaken,
                onAgain: startAgain,
                links: PastWorkoutLinks(
                    share: { AnyView(ShareSheet(moments: [$0], sync: sync)) },
                    edit: { AnyView(EditSetsScreen(workout: $0)) }),
                recap: { AnyView(RecapScreen(period: $0)) }
            )
            .pageWidth()
        }
    }

    var youTab: SteadyTab<some View> {
        SteadyTab(inputs: inputs) {
            // Reads how sync is going, which changes on every pass: here it redraws You alone.
            SettingsScreen(version: version, sync: sync, permissions: permissions, onRoute: open)
                .pageWidth()
        }
    }

    /// Moves the tabs' day and time on: back in the app, on a new day and once a
    /// workout closes. Not within the same minute, so launch builds them once.
    func freshenNow() {
        let latest = Date.now
        guard latest.timeIntervalSince(now) > 60 || !Calendar.current.isDate(latest, inSameDayAs: now) else { return }
        now = latest
    }
}
