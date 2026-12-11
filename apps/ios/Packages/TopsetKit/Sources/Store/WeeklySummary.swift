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
        guard enabled, let week = Calendar.iso.dateInterval(of: .weekOfYear, for: now) else {
            AppNotifications.scheduleWeekly(
                AppNotifications.weekly(workouts: 0, sets: 0, headline: nil), enabled: false)
            return
        }
        let workouts = (try? context.fetch(WorkoutQuery.completed(in: week))) ?? []
        let sets = workouts.map { WorkoutQuery.figures(of: $0).workingSets }.reduce(0, +)
        let recent = ((try? context.fetch(ReportQuery.all())) ?? [])
            .first { $0.kind == .weekly && now.timeIntervalSince($0.createdAt) < 7 * 86_400 }
        let message = AppNotifications.weekly(workouts: workouts.count, sets: sets, headline: recent?.headline)
        AppNotifications.scheduleWeekly(message, enabled: true)
    }
}
