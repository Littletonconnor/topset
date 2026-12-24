import Store
import SwiftUI
import Training

/// When the live run or walk is on screen.
extension AppTabs {
    /// The run's live screen; one at a time.
    func openRun(_ start: RunStart) {
        guard runs.current == nil else { return }
        runs.open(start)
        runShown = runs.current != nil
    }

    /// A picture on the Train tab: its 3-2-1 opens on the tap. One at a time,
    /// so one under way opens again instead.
    func startCardio(_ kind: CardioActivity) {
        guard runs.current == nil else {
            runShown = true
            return
        }
        CardioMemory().choose(kind)
        let start = RunStart(activity: kind)
        guard let gate = runHealth, gate.needsAsking else { return openRun(start) }
        Task {
            await gate.ask()
            openRun(start)
        }
    }

    /// Train is on screen: read now whether Health's sheet comes first, so a tap never waits to know.
    func readRunHealth() async {
        guard selection == .programs, runs.current == nil else { return }
        let gate = RunHealthGate(permissions: permissions)
        await gate.check()
        runHealth = gate
    }

    /// A tap on the run's Live Activity: its screen, over whatever is open.
    /// iOS shows one cover at a time, so a sheet or the workout closes first.
    func showRun() {
        guard runs.current != nil, !runShown else { return }
        if workout != nil {
            runNext = true
            minimizeWorkout()
        } else if sheet != nil {
            runNext = true
            sheet = nil
        } else {
            runShown = true
        }
    }

    func openWaitingRun() {
        guard runNext else { return }
        runNext = false
        if runs.current != nil { runShown = true }
    }

    /// A run the app closed on opens again by itself. With a workout or a
    /// sheet open it waits in the bar above the tab bar.
    func openReturnedRun() {
        guard runs.cameBack else { return }
        runs.cameBack = false
        if !RunAccessoryBar.available {
            showRun()
        } else if workout == nil, sheet == nil, WorkoutLog(context: context).activeWorkout() == nil {
            runShown = true
        }
    }
}
