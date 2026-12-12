import Activities
import Foundation
import WidgetKit

/// One moment of a widget that draws from the app's snapshot.
nonisolated struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot

    /// What the gallery shows: a sample week, never the lifter's own data.
    static let sample = SnapshotEntry(date: .now, snapshot: WidgetSamples.snapshot)

    /// The gallery's workout in progress, for previews.
    static let running = SnapshotEntry(date: .now, snapshot: WidgetSamples.runningSnapshot)
}
