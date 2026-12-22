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

    /// After a workout closes: save it to Health and redraw the widgets, a
    /// frame later so closing the workout is never held up.
    func afterWorkout() {
        Task {
            await Task.yield()
            writeWidgets()
            await health.exportWorkouts(since: Date.now.addingTimeInterval(-86_400))
        }
    }

    /// Writes what the widgets show and sets the workout reminders; each is
    /// skipped when nothing changed.
    func writeWidgets() {
        WorkoutReminders.update(in: context)
        WidgetSnapshotStore.write(WidgetSnapshotBuilder.snapshot(in: context))
    }

    /// The running program's newest check-in, from a link that once opened Reports.
    func openLatestCheckIn() async {
        guard let program = ProgramBook(context: context).activeProgram(),
            let week = CheckInBuilder(context: context).weeks(of: program).first,
            let checkIn = await CheckInBuilder.build(
                in: context.container, programID: program.id, week: week, at: .now)
        else { return }
        sheet = .checkIn(checkIn)
    }

    func open(_ link: DeepLink) {
        switch link {
        case .workout: workout = WorkoutLog(context: context).activeWorkout()
        case .exercise(let id): sheet = .exercise(id)
        case .proposal(let id): sheet = .review(id)
        case .reports: Task { await openLatestCheckIn() }
        case .friend(let code): sheet = .friendInvite(code)
        case .challengeResult(let id): sheet = .challengeResult(id)
        }
    }
}
