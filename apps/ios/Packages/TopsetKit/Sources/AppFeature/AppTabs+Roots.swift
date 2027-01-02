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
    private func inputs(for tab: AppTab) -> TabInputs {
        TabInputs(now: times[tab], athleteID: athlete.id, reduceMotion: reduceMotion)
    }

    var homeTab: SteadyTab<some View> {
        let inputs = inputs(for: .home)
        return SteadyTab(inputs: inputs) {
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
        var inputs = inputs(for: .programs)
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
        var inputs = inputs(for: .history)
        inputs.calendarAsked = calendarAsked
        inputs.added = added?.batchID
        return SteadyTab(inputs: inputs) {
            HistoryScreen(
                onStart: { open(HomeRoute.startWorkout) }, onImport: { sheet = .importHistory },
                added: $added,
                calendarAsked: $calendarAsked,
                onAgain: startAgain,
                links: PastWorkoutLinks(
                    share: { AnyView(ShareSheet(moments: [$0], sync: sync)) },
                    edit: { AnyView(EditSetsScreen(workout: $0)) }),
                onWeek: { openWeek($0) },
                recap: { AnyView(RecapScreen(period: $0) { AnyView(ExerciseScreen(exerciseID: $0)) }) }
            )
            .pageWidth()
        }
    }

    var youTab: SteadyTab<some View> {
        SteadyTab(inputs: inputs(for: .you)) {
            // Reads how sync is going, which changes on every pass: here it redraws You alone.
            SettingsScreen(
                version: version, sync: sync, permissions: permissions,
                findPeople: { AnyView(FindPeopleScreen(sync: sync)) }, onRoute: open
            )
            .pageWidth()
        }
    }

    /// Moves the tabs' day and time on: back in the app, on a new day and once a
    /// workout closes. The tab in front goes now and each of the others in a
    /// moment of its own, so the screen never waits for one nobody is looking at.
    /// A workout covers them all: they wait until it closes.
    func freshenNow() {
        guard workout == nil else { return }
        let latest = Date.now
        times.moveSky(to: latest)
        let front = selection
        let old = times.old(at: latest, front: front)
        guard !old.isEmpty else { return }
        catchingUp?.cancel()
        catchingUp = Task {
            for tab in old where tab != front {
                try? await Task.sleep(for: .milliseconds(200))
                guard !Task.isCancelled else { return }
                times.move(tab, to: latest)
            }
        }
        times.move(front, to: latest)
    }

    /// The app is on screen again: what can't wait for the first frame, each part timed.
    func handleReturn() {
        var watch = Stopwatch()
        closeForgotten()
        freshenNow()
        let tabs = watch.lap()
        WorkoutActivity.clearRestOver()
        let alert = watch.lap()
        runs.reopen()
        ReturnWatch.current.handled(tabs: tabs, alert: alert, run: watch.lap())
    }
}
