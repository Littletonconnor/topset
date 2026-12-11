import Activities
import Foundation
import WidgetKit

/// Today and This week: one entry from the latest snapshot, redrawn at
/// midnight so "today" moves on, and sooner whenever the app writes.
nonisolated struct SnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry {
        .sample
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        completion(context.isPreview ? .sample : entry(at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let now = Date.now
        completion(Timeline(entries: [entry(at: now)], policy: .after(Self.nextDay(after: now))))
    }

    private func entry(at date: Date) -> SnapshotEntry {
        SnapshotEntry(date: date, snapshot: WidgetSnapshotStore.read())
    }

    /// The start of tomorrow in the lifter's calendar.
    static func nextDay(after date: Date, calendar: Calendar = .current) -> Date {
        calendar.nextDate(after: date, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime)
            ?? date.addingTimeInterval(86_400)
    }
}
