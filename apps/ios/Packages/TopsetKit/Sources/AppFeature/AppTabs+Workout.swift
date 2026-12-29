import Friends
import Health
import History
import Home
import Logging
import Programs
import Proposals
import Store
import SwiftUI

/// What the live workout opens from other features: Ask your AI about today
/// or a lift, a lift's plan from now on, your AI's change to today, and a
/// lift's whole history, and the share card from the summary.
extension AppTabs {
    var accessoryBar: WorkoutAccessoryBar {
        WorkoutAccessoryBar(
            workout: minimized, athlete: athlete, run: runs.current, runShown: runShown, onOpen: { reopen() },
            onOpenRun: { runShown = true })
    }

    var practiceCover: PracticeCover {
        PracticeCover(
            athlete: athlete, start: $practice, onFindProgram: { programAfterSheet = .forMe }, onDismiss: afterPractice)
    }

    var workoutLinks: WorkoutLinks {
        WorkoutLinks { link, onSaved in
            switch link {
            case .ask(let plan):
                AnyView(
                    AskAISheet(topic: .workout(plan, exerciseID: nil)) {
                        sheetAfterCover = .connectAI
                        minimizeWorkout()
                    })
            case .askSession(let date):
                AnyView(
                    AskAISheet(topic: .session(date: date)) {
                        sheetAfterCover = .connectAI
                        minimizeWorkout()
                    })
            case .editFromNowOn(let plan, let slotKey):
                AnyView(FromNowOnSheet(plan: plan, slotKey: slotKey, onSaved: onSaved))
            case .review(let proposalID):
                AnyView(ProposalReviewScreen(proposalID: proposalID) { _ in })
            case .exerciseHistory(let exerciseID):
                AnyView(ExerciseScreen(exerciseID: exerciseID).environment(\.addFriendsLink, nil))
            case .share(let moments):
                AnyView(ShareSheet(moments: moments, sync: sync))
            case .countsFor(let localDate):
                AnyView(CountsForCard(localDate: localDate, sync: sync))
            }
        }
    }

    /// Changes when the running workout does, open or minimized, or the lifter
    /// turns the sound at the end of a rest on or off.
    var liveSessionKey: String {
        "\((workout ?? minimized)?.id ?? "")|\(WorkoutActivity.soundsRestEnd(for: athlete))"
    }

    func followLiveSession() {
        let running = workout ?? minimized
        liveSession.follow(
            workoutID: running?.id, startedAt: running?.startedAt,
            wanted: WorkoutActivity.soundsRestEnd(for: athlete))
    }

    func reopen() {
        workout = minimized
        minimized = nil
    }

    /// Closes the workout to the bar above the tabs; it keeps running.
    func minimizeWorkout() { close() }

    func close() {
        minimized = WorkoutLog(context: context).activeWorkout()
        workout = nil
    }

    /// The workout left the screen: by its own buttons, or pulled down, which
    /// iOS allows on a screen that zoomed out of a card and which calls nothing
    /// else. Still running, it rides above the tabs.
    func workoutClosed() {
        if minimized == nil { minimized = WorkoutLog(context: context).workoutToResume() }
        sync.schedule()
        afterWorkout()
    }

    /// Back in the app on a later day, a workout left with nothing logged closes, so Today is today's.
    func closeForgotten() {
        guard let running = workout ?? minimized, running.status == .inProgress, WorkoutLog.isForgotten(running)
        else { return }
        WorkoutActivity.end(workoutID: running.id)
        guard workout == nil else {
            workout = nil
            return
        }
        minimized = WorkoutLog(context: context).workoutToResume()
    }

    /// Finished on the Watch: its screen and the bar above the tabs go.
    func putWorkoutAway() {
        workout = nil
        minimized = nil
    }

    /// A workout still running on the account came back after the tabs opened: it takes the bar above them, or Today
    /// has neither its Start nor a way into it.
    func showRestored() {
        guard workout == nil, minimized == nil else { return }
        minimized = WorkoutLog(context: context).workoutToResume()
    }

    /// Finished on the lifter's other phone while it was in the bar: it leaves the bar and the Lock Screen.
    func dropFinishedElsewhere() {
        guard let finished = minimized, finished.status == .completed else { return }
        WorkoutActivity.end(workoutID: finished.id)
        minimized = nil
    }

    /// A route from Today: what it opens zooms out of the card that was tapped.
    /// Set before the open, in the same update, and only while nothing is
    /// open, so a screen already showing keeps its transition.
    func openFromHome(_ route: HomeRoute) {
        if workout == nil, sheet == nil { zoomSource = reduceMotion ? nil : route.zoomID }
        open(route)
    }

    func afterWorkoutCover() {
        zoomSource = nil
        openWaitingRun()
        openSheetAfterCover()
        offerHealth()
    }

    /// Apple Health, asked once: after the first finished workout, when there is something to save to it.
    private func offerHealth() {
        guard minimized == nil, !(athlete.preferences?.askedForHealth ?? false), WorkoutQuery.count(in: context) > 0
        else { return }
        Task {
            guard await permissions.healthNeedsAsking(), sheet == nil, workout == nil, !runShown else { return }
            sheet = .health
        }
    }

    /// Health's own sheet, then the workout just finished goes in.
    func allowHealth() async {
        await permissions.requestHealth()
        await health.exportWorkouts(since: Date.now.addingTimeInterval(-86_400))
    }

    /// The sheet that waited for the workout, the run or the practice pages to close.
    func openSheetAfterCover() {
        guard let waiting = sheetAfterCover, workout == nil, !runShown, practice == nil else { return }
        sheetAfterCover = nil
        sheet = waiting
    }

    /// The practice has closed: Find my program from its end, or the sheet that waited.
    func afterPractice() {
        guard let start = programAfterSheet else { return openSheetAfterCover() }
        programAfterSheet = nil
        selection = .programs
        programStart = start
    }

    /// Do this again from History: a new workout with the past one's lifts,
    /// or the running workout when one is already going.
    func startAgain(_ past: Workout) {
        let log = WorkoutLog(context: context)
        workout = log.again(past, for: athlete) ?? log.activeWorkout()
    }
}
