import Foundation
import HealthKit
import Store
import SwiftData

/// Workouts the Apple Watch measures: its heart rate and calories are in the
/// entry it saves, so that one is kept and the phone writes none of its own.
extension HealthService {
    /// Opens Topset on the Watch, already measuring, when a workout starts on the phone.
    public func openWatchApp() async {
        guard isAvailable else { return }
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        configuration.locationType = .indoor
        // Off the wrist or out of reach is normal: the lifter opens it there instead.
        let opened = (try? await store.startWatchApp(toHandle: configuration)) != nil
        Diagnostics.note("watch app asked to open", area: "watch", ["opened": .bool(opened)])
    }

    public func watchIsRecording(_ workoutID: String) {
        WatchRecordings(defaults: defaults).add(workoutID)
    }

    /// Takes the id of the entry the Watch saved; nil when it saved none, and the phone writes its own.
    public func watchSaved(_ workoutID: String, as healthID: UUID?) async {
        WatchRecordings(defaults: defaults).remove(workoutID)
        let log = WorkoutLog(context: container.mainContext)
        guard let healthID, let workout = log.workout(workoutID) else {
            await exportWorkouts(since: Date.now.addingTimeInterval(-7 * 86_400))
            return
        }
        let export = WorkoutExport(store: store)
        guard let own = workout.healthWorkoutID else {
            log.recordHealthWorkout(workout, id: healthID)
            for cardio in CardioSession.of(workout) { await export.write(cardio) }
            return
        }
        // The phone gave up waiting and wrote its own: the Watch's says more.
        guard own != healthID.uuidString else { return }
        await export.remove(id: own)
        log.replaceHealthWorkout(workout, with: healthID)
    }
}
