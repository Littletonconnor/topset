import Contracts
import Foundation
import SwiftData
import Training

extension UsualStart {
    /// The times in use, weekday then weekend, so a few minutes either way never move a reminder.
    static let key = "reminders.usualStart"
    /// Enough recent workouts for six on weekdays and six on weekends, for most lifters.
    private static let read = 30

    /// Read from the workouts logged in Topset: one brought in from another
    /// app, or logged by an AI, may not say when it started. Runs and classes
    /// keep hours of their own.
    @MainActor
    public static func read(in context: ModelContext, defaults: UserDefaults = .standard) -> UsualStart? {
        remember(from(context, saved: saved(in: defaults)), in: defaults)
    }

    /// The same, for Today: worked out on a context of its own off the main actor, so a refresh never waits for it.
    @MainActor
    static func load(from container: ModelContainer, defaults: UserDefaults = .standard) async -> UsualStart? {
        remember(await load(from: container, saved: saved(in: defaults)), in: defaults)
    }

    @concurrent
    private static func load(from container: ModelContainer, saved: [Int]) async -> UsualStart? {
        from(ModelContext(container), saved: saved)
    }

    private static func saved(in defaults: UserDefaults) -> [Int] { defaults.array(forKey: key) as? [Int] ?? [] }

    private static func remember(_ usual: UsualStart?, in defaults: UserDefaults) -> UsualStart? {
        guard let usual else { return nil }
        let now = [usual.weekday, usual.weekend]
        if now != saved(in: defaults) { defaults.set(now, forKey: key) }
        return usual
    }

    private static func from(_ context: ModelContext, saved: [Int]) -> UsualStart? {
        var newest = WorkoutQuery.completed()
        newest.fetchLimit = read
        let workouts = Diagnostics.attempt { try context.fetch(newest) } ?? []
        let before = saved.count == 2 ? (weekday: saved[0], weekend: saved[1]) : nil
        return UsualStart(workouts.compactMap(start), before: before)
    }

    private static func start(_ workout: Workout) -> Start? {
        guard workout.importID == nil, workout.healthSource == nil, !workout.isTimeAssumed,
            workout.exercises.contains(where: { !CardioExercises.isCardio($0.exerciseID) })
        else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        // The clock where they trained, not where they are now.
        calendar.timeZone = TimeZone(identifier: workout.timeZone) ?? .current
        let time = calendar.dateComponents([.hour, .minute, .weekday], from: workout.startedAt)
        guard let hour = time.hour, let minute = time.minute, let weekday = time.weekday else { return nil }
        return Start(
            minutes: hour * 60 + minute, isWeekend: weekday == 1 || weekday == 7, day: workout.localDate)
    }
}
