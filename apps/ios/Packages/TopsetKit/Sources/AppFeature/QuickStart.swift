import Activities
import Foundation
import Home
import Store
import SwiftData

/// Start workout from Siri, Shortcuts, Control Center or the Action button.
/// iOS brings the app forward and runs it, sometimes before the tabs are on
/// screen, so the workout is written first and the tabs then open whichever
/// one is running.
@MainActor
enum QuickStart {
    static func install(container: ModelContainer, router: NotificationRouter) {
        LiveWorkoutActions.shared.startWorkout = {
            start(in: container.mainContext)
            router.link = .workout
        }
    }

    /// Today's workout, started, or the one already running. Nil when there is
    /// a choice to make on Today, or setup is still to finish.
    @discardableResult
    static func start(in context: ModelContext, now: Date = .now) -> Workout? {
        guard let athlete = Profile(context: context).current(), athlete.setupStep == nil else { return nil }
        let log = WorkoutLog(context: context)
        if let running = log.activeWorkout() { return running }
        return switch TodayStart.resolve(in: context, now: now) {
        case .day(let day): log.start(day, for: athlete, at: now)
        case .again(let next): log.again(next.workoutID, for: athlete, at: now)
        case .empty: log.start(at: now)
        case .choose: nil
        }
    }
}
