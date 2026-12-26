import Activities
import Contracts
import Foundation
import Home
import Settings
import Store
import SwiftData
import WatchSync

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
        router.keepGoing = { WorkoutLog(context: container.mainContext).keepGoing($0) }
        router.moveToTomorrow = { WorkoutReminders.moveToTomorrow($0, in: container.mainContext) }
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

    /// What `start` would start, for the Watch to name. Nil when the lifter
    /// chooses on the phone first, or the workout has no lifts yet to log.
    static func today(in context: ModelContext, now: Date = .now) -> PhoneState.Today? {
        guard let athlete = Profile(context: context).current(), athlete.setupStep == nil else { return nil }
        let day: ProgramDay? =
            switch TodayStart.resolve(in: context, now: now) {
            case .day(let day): day
            case .again(let next): next.day
            case .empty, .choose: nil
            }
        return day.map { day in
            let lifts = day.prescriptions.map { Catalog.exercise($0.exerciseID)?.name ?? $0.exerciseID }
            return PhoneState.Today(name: day.name, lifts: lifts)
        }
    }
}
