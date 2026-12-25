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
    /// What the phone held when the widgets were last written.
    private static var written: PhoneMark?

    static func start(in context: ModelContext) {
        // Opening and leaving the app with nothing logged changes nothing the widgets show.
        let mark = PhoneMark(LocalDate.string(for: .now))
        guard mark != written else { return }
        refresh?.cancel()
        end()
        // iOS may call this off the main thread: hop back before touching anything.
        allowance = UIApplication.shared.beginBackgroundTask(withName: "widgets") { @Sendable in
            Task { @MainActor in end() }
        }
        // Held by the task: a context doesn't keep its container, and using one whose container is gone crashes.
        let container = context.container
        refresh = Task {
            var watch = Stopwatch()
            let lifts = await WidgetSnapshotBuilder.lifts(in: container)
            let liftsMs = watch.lap()
            guard !Task.isCancelled else { return }
            let snapshot = WidgetSnapshotBuilder.snapshot(in: container.mainContext, lifts: lifts)
            let mainMs = watch.lap()
            await save(snapshot)
            Diagnostics.note(
                "widgets written", area: "widgets",
                ["lifts_ms": .double(liftsMs), "main_ms": .double(mainMs), "save_ms": .double(watch.lap())])
            // A newer refresh owns the mark and the time iOS gave.
            guard !Task.isCancelled else { return }
            written = mark
            end()
        }
    }

    /// The file is read, compared and written off the main actor; nothing is written when nothing changed.
    @concurrent
    private nonisolated static func save(_ snapshot: WidgetSnapshot) async {
        WidgetSnapshotStore.write(snapshot)
    }

    private static func end() {
        guard allowance != .invalid else { return }
        UIApplication.shared.endBackgroundTask(allowance)
        allowance = .invalid
    }
}
