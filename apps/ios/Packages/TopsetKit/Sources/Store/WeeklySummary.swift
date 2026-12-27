import Foundation
import SwiftData
import Training

/// Sunday evening's summary of the week, off by default. The phone can't work
/// anything out when it fires, so it is scheduled with this week's numbers
/// each time the app leaves the screen, and leads with the AI's latest
/// check-in headline when one came in the past week.
@MainActor
public enum WeeklySummary {
    public static func schedule(in context: ModelContext, now: Date = .now) {
        let enabled = Profile(context: context).current()?.preferences?.notifyWeeklySummary ?? false
        guard enabled, let week = Calendar.iso.dateInterval(of: .weekOfYear, for: now), let sunday = due(now: now)
        else { return AppNotifications.dropWeekly() }
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: week)) } ?? []
        let sets = workouts.map { WorkoutQuery.figures(of: $0).workingSets }.reduce(0, +)
        let recent = (Diagnostics.attempt { try context.fetch(ReportQuery.all()) } ?? [])
            .first { $0.kind == .weekly && now.timeIntervalSince($0.createdAt) < 7 * 86_400 }
        let message = AppNotifications.weekly(workouts: workouts.count, sets: sets, headline: recent?.headline)
        AppNotifications.scheduleWeekly(message, at: sunday)
    }

    /// This week's Sunday at 6 PM, or nil once it has passed: next Sunday's
    /// numbers aren't in yet, and these would be a week old by then.
    static func due(now: Date, calendar: Calendar = .iso) -> Date? {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now),
            let sunday = calendar.date(byAdding: .day, value: 6, to: week.start),
            let evening = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: sunday)
        else { return nil }
        return evening > now ? evening : nil
    }

    /// Two full calendar weeks have passed since the first workout, so the
    /// weekly summary has something to say: when Workout complete offers it.
    public static func pastTwoWeeks(first: Date, now: Date) -> Bool {
        let calendar = Calendar.iso
        guard let firstWeek = calendar.dateInterval(of: .weekOfYear, for: first)?.start,
            let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start,
            let third = calendar.date(byAdding: .weekOfYear, value: 2, to: firstWeek)
        else { return false }
        return thisWeek >= third
    }

    /// True when Workout complete should offer the summary: it's off and two
    /// full weeks of training are behind the lifter.
    public static func offerDue(in context: ModelContext, now: Date = .now) -> Bool {
        guard let preferences = Profile(context: context).current()?.preferences,
            !preferences.notifyWeeklySummary
        else { return false }
        var first = WorkoutQuery.completed()
        first.sortBy = [SortDescriptor(\.startedAt, order: .forward)]
        first.fetchLimit = 1
        guard let start = Diagnostics.attempt({ try context.fetch(first) })?.first?.startedAt else { return false }
        return pastTwoWeeks(first: start, now: now)
    }

    /// Turns the summary on from the offer, once iOS allows notifications:
    /// asks iOS if it never has. False, and the summary stays off, when iOS
    /// says no.
    public static func turnOn(in context: ModelContext, permissions: SystemPermissions) async -> Bool {
        guard let preferences = Profile(context: context).current()?.preferences else { return false }
        let allowed = await permissions.allowNotifications(for: preferences)
        if allowed { preferences.notifyWeeklySummary = true }
        Profile(context: context).save()
        if allowed { schedule(in: context) }
        return allowed
    }
}
