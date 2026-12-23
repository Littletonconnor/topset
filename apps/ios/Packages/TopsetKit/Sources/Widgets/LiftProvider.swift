import Activities
import Foundation
import WidgetKit

/// One moment of the One lift widget: the lift it follows, if any yet.
nonisolated struct LiftEntry: TimelineEntry {
    let date: Date
    let lift: WidgetSnapshot.Lift?
}

/// One lift: the chosen lift from the latest snapshot, or the most-trained
/// one when none is chosen or the chosen one has dropped out.
nonisolated struct LiftProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> LiftEntry {
        LiftEntry(date: .now, lift: WidgetSamples.lift)
    }

    func snapshot(for configuration: SelectLiftIntent, in context: Context) async -> LiftEntry {
        if context.isPreview { return placeholder(in: context) }
        return entry(for: configuration.lift?.id, at: .now)
    }

    func timeline(for configuration: SelectLiftIntent, in context: Context) async -> Timeline<LiftEntry> {
        Timeline(
            entries: SnapshotProvider.moments(from: .now).map { entry(for: configuration.lift?.id, at: $0) },
            policy: .after(SnapshotProvider.nextDay(after: .now)))
    }

    private func entry(for id: String?, at date: Date) -> LiftEntry {
        LiftEntry(date: date, lift: Self.lift(id, in: WidgetSnapshotStore.read()))
    }

    static func lift(_ id: String?, in snapshot: WidgetSnapshot) -> WidgetSnapshot.Lift? {
        snapshot.lifts.first { $0.id == id } ?? snapshot.lifts.first
    }
}
