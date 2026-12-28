import Foundation
import SwiftData
import Training

/// The one notification that a week is ready to look back on: 6 PM on its last
/// day, for a week whose page hasn't been opened. Off by default. The phone
/// can't work anything out when it fires, so it is scheduled with the week so
/// far each time the app leaves the screen.
@MainActor
public enum WeeklySummary {
    public static func schedule(in context: ModelContext, now: Date = .now) async {
        let enabled = Profile(context: context).current()?.preferences?.notifyWeeklySummary ?? false
        guard enabled, let ending = await CheckInBuilder.ending(in: context.container, at: now)
        else { return AppNotifications.dropWeekly() }
        AppNotifications.scheduleWeekly(AppNotifications.weekly(ending.week), at: ending.at)
    }

    /// Two full calendar weeks have passed since the first workout, so the
    /// week's page has something to compare: when it offers the notification.
    public static func pastTwoWeeks(first: Date, now: Date) -> Bool {
        let calendar = Calendar.iso
        guard let firstWeek = calendar.dateInterval(of: .weekOfYear, for: first)?.start,
            let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start,
            let third = calendar.date(byAdding: .weekOfYear, value: 2, to: firstWeek)
        else { return false }
        return thisWeek >= third
    }

    /// True when a week's page should offer the notification: it's off and two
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

    /// Turns it on from the offer, once iOS allows notifications:
    /// asks iOS if it never has. False, and it stays off, when iOS
    /// says no.
    public static func turnOn(in context: ModelContext, permissions: SystemPermissions) async -> Bool {
        guard let preferences = Profile(context: context).current()?.preferences else { return false }
        let allowed = await permissions.allowNotifications(for: preferences)
        if allowed { preferences.notifyWeeklySummary = true }
        Profile(context: context).save()
        if allowed { await schedule(in: context) }
        return allowed
    }
}
