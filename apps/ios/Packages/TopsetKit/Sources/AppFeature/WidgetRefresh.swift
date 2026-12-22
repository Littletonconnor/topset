import Activities
import Home
import Store
import SwiftData
import UIKit

/// Writes what the widgets show. The long part, six months of lifts, is read
/// off the main actor, so neither launch nor closing a workout waits for it.
/// iOS is asked for the time to finish, because the app is often leaving the
/// screen when this runs. A newer refresh replaces one still reading.
@MainActor
enum WidgetRefresh {
    private static var refresh: Task<Void, Never>?
    private static var allowance: UIBackgroundTaskIdentifier = .invalid

    static func start(in context: ModelContext) {
        refresh?.cancel()
        end()
        // iOS may call this off the main thread: hop back before touching anything.
        allowance = UIApplication.shared.beginBackgroundTask(withName: "widgets") { @Sendable in
            Task { @MainActor in end() }
        }
        refresh = Task {
            var watch = Stopwatch()
            let lifts = await WidgetSnapshotBuilder.lifts(in: context.container)
            let liftsMs = watch.lap()
            guard !Task.isCancelled else { return }
            // Skipped when nothing changed.
            WidgetSnapshotStore.write(WidgetSnapshotBuilder.snapshot(in: context, lifts: lifts))
            Diagnostics.note(
                "widgets written", area: "widgets", ["lifts_ms": .double(liftsMs), "main_ms": .double(watch.lap())])
            end()
        }
    }

    private static func end() {
        guard allowance != .invalid else { return }
        UIApplication.shared.endBackgroundTask(allowance)
        allowance = .invalid
    }
}
