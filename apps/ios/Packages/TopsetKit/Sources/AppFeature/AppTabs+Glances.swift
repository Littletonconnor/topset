import Activities
import Foundation
import Health
import Home
import Settings
import Store
import SwiftData

/// Everything outside the app's own screens: Apple Health, the widgets'
/// snapshot and links from widgets and the Live Activity.
extension AppTabs {
    /// Reads recent days from Apple Health, then sends any that changed.
    func refreshHealth() async {
        if await health.refresh() > 0 { sync.schedule() }
    }

    /// Shows Health's permission sheet from the readiness card, then reads.
    func connectHealth() {
        Task {
            if await health.requestAccess() > 0 { sync.schedule() }
        }
    }

    /// After a workout closes: save it to Health , redraw the widgets and
    /// set the reminders, a frame later so closing the workout is never held up.
    func afterWorkout() {
        Task {
            await Task.yield()
            WidgetRefresh.start(in: context)
            WorkoutReminders.update(in: context)
            // A lift trained for the first time has a set to work its goal out from.
            await ProgramBook(context: context).setMissingGoals()
            await health.exportWorkouts(since: Date.now.addingTimeInterval(-86_400))
        }
    }

    /// The running program on its newest finished week, or this week before one has, from
    /// Sunday's summary and links that once opened Reports. With no program, History has the week.
    func openLatestWeek() {
        guard let program = ProgramBook(context: context).activeProgram() else {
            sheet = nil
            selection = .history
            return
        }
        openWeek(CheckInBuilder.weeks(of: program).first ?? program.calendar?.currentWeek() ?? 1)
    }

    /// The running program on the week under way.
    func openThisWeek() {
        openWeek(ProgramBook(context: context).activeProgram()?.calendar?.currentWeek() ?? 1)
    }

    /// A week of the running program, on the Train tab.
    func openWeek(_ week: Int) {
        sheet = nil
        selection = .programs
        programWeek = week
    }

    func open(_ link: DeepLink) {
        switch link {
        case .workout: openRunningWorkout()
        case .run: showRun()
        case .exercise(let id): openSheet(.exercise(id))
        case .proposal(let id): openSheet(.review(id))
        case .reports:
            uncoverTabs()
            openLatestWeek()
        case .friend(let code): openSheet(.friendInvite(code))
        case .sharedProgram(let code): openSheet(.sharedProgram(code))
        case .challengeResult(let id): openSheet(.challengeResult(id))
        }
    }

    /// A link's sheet, at once or as soon as what covers the tabs has closed.
    private func openSheet(_ next: AppSheet) {
        guard workout != nil || runShown || practice != nil else {
            sheet = next
            return
        }
        sheetAfterCover = next
        uncoverTabs()
    }

    /// Puts the workout or a run under way in the bar above the tabs, and closes the practice pages. A run counting
    /// down or on its summary stays until the lifter closes it.
    private func uncoverTabs() {
        practice = nil
        if workout != nil { minimizeWorkout() }
        if RunAccessoryBar.available, let run = runs.current, run.tracker != nil, run.saved == nil { runShown = false }
    }

    /// The running workout over whatever is open, or Today when none runs. A
    /// sheet closes first, and a live run keeps the screen with the workout in the bar.
    private func openRunningWorkout() {
        guard let running = WorkoutLog(context: context).activeWorkout() else {
            sheet = nil
            selection = .home
            return
        }
        if runShown {
            minimized = running
        } else if sheet != nil {
            workoutAfterSheet = true
            sheet = nil
        } else {
            workout = running
        }
    }
}
