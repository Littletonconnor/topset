import Contracts
import Foundation
import SwiftData
import Training

/// The reminders to send in the next four weeks, from the lifter's settings, program and workouts.
public enum ReminderNotes {
    /// 6 PM, until the lifter picks a time or Topset knows theirs.
    public static let defaultMinutes = 18 * 60
    /// When Today first asked whether to remind; it asks for a week, once.
    static let askedKey = "reminders.askedAt"
    private static let asksFor: TimeInterval = 7 * 86_400

    /// None while the setting is off.
    @MainActor
    public static func due(in context: ModelContext, now: Date, defaults: UserDefaults = .standard) -> [ReminderNote] {
        guard let athlete = Profile(context: context).current(), let preferences = athlete.preferences,
            preferences.notifyReminder
        else { return [] }
        let trainedToday = hasLifted(on: now, in: context)
        let book = ProgramBook(context: context)
        let running = book.activeProgram().flatMap { book.running($0, now: now) }
        let waiting = book.waitingProgram().flatMap { book.running($0, now: now) }
        // No time picked: half an hour before they usually start.
        let usual = preferences.reminderMinutes == nil ? UsualStart.read(in: context, defaults: defaults) : nil
        let comeback = book.comeback(for: athlete)
        let plan = WorkoutReminderPlan(
            program: running, waiting: waiting, trainingDays: athlete.trainingDays,
            minutes: preferences.reminderMinutes ?? usual.map { UsualStart.reminder(for: $0.weekday) }
                ?? defaultMinutes,
            weekendMinutes: usual.map { UsualStart.reminder(for: $0.weekend) }, comeback: comeback)
        return book.notes(
            for: plan.reminders(now: now, trainedToday: trainedToday),
            again: running == nil && waiting == nil ? comeback?.days.first : nil)
    }

    /// Whether today's lifting is done. A morning run leaves the evening's workout to remind of.
    @MainActor
    public static func hasLifted(on now: Date, in context: ModelContext) -> Bool {
        let today = DateInterval(start: Calendar.current.startOfDay(for: now), end: now)
        return (Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: today)) } ?? []).contains(
            where: \.hasLift)
    }

    /// The lifter's usual start, when Today should ask whether to remind them
    /// before it. Never of someone who once picked a time.
    @MainActor
    public static func ask(
        in context: ModelContext, now: Date, defaults: UserDefaults = .standard
    ) async -> UsualStart? {
        guard let preferences = Profile(context: context).current()?.preferences, !preferences.notifyReminder,
            preferences.reminderMinutes == nil
        else { return nil }
        let asked = defaults.object(forKey: askedKey) as? Date
        if let asked, now.timeIntervalSince(asked) >= asksFor { return nil }
        guard let usual = await UsualStart.load(from: context.container, defaults: defaults), usual.isSteady else {
            return nil
        }
        if asked == nil { defaults.set(now, forKey: askedKey) }
        return usual
    }
}
