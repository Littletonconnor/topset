import Activities
import DesignSystem
import Foundation
import WidgetKit

/// Today and This week: the latest snapshot, redrawn when the light on the
/// landscape changes and at midnight, so "today" moves on, and sooner whenever
/// the app writes. Tomorrow's first picture is ready ahead, since iOS may
/// ask for a new timeline late.
nonisolated struct SnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry {
        .sample
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        completion(context.isPreview ? .sample : entry(at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let now = Date.now
        let entries = (Self.moments(from: now) + [Self.nextDay(after: now)]).map { entry(at: $0) }
        completion(Timeline(entries: entries, policy: .after(Self.nextDay(after: now))))
    }

    private func entry(at date: Date) -> SnapshotEntry {
        SnapshotEntry(date: date, snapshot: WidgetSnapshotStore.read())
    }

    /// Now, and each hour left today when the light turns: dawn, day, dusk and night.
    static func moments(from now: Date, calendar: Calendar = .current) -> [Date] {
        let midnight = nextDay(after: now, calendar: calendar)
        let turns = TrailLight.turns.compactMap {
            calendar.nextDate(
                after: now, matching: DateComponents(hour: $0, minute: 0), matchingPolicy: .nextTime)
        }
        return [now] + turns.filter { $0 < midnight }
    }

    /// The start of tomorrow in the lifter's calendar.
    static func nextDay(after date: Date, calendar: Calendar = .current) -> Date {
        calendar.nextDate(after: date, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime)
            ?? date.addingTimeInterval(86_400)
    }
}
