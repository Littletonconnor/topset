import Store
import UIKit

/// Asks iOS for a few seconds after the app leaves the screen, so the pass
/// that starts then can finish. Without it the app is suspended mid-request
/// and the change waits until the lifter opens Topset again.
@MainActor
enum BackgroundSync {
    private static var task: UIBackgroundTaskIdentifier = .invalid
    private static var runsTask: UIBackgroundTaskIdentifier = .invalid

    static func flush(_ sync: SyncService) {
        end()
        // iOS may call this off the main thread: hop back before touching anything.
        task = UIApplication.shared.beginBackgroundTask(withName: "sync") { @Sendable in
            Task { @MainActor in end() }
        }
        Task {
            await sync.flush()
            end()
        }
    }

    /// Sends what is waiting and returns once it is sent, for a wake that
    /// must not end before the send does (a run Health handed over). If iOS
    /// runs out of time first, the task ends and the send waits for the next pass.
    static func send(_ sync: SyncService) async {
        endRuns()
        // iOS may call this off the main thread: hop back before touching anything.
        runsTask = UIApplication.shared.beginBackgroundTask(withName: "sync.runs") { @Sendable in
            Task { @MainActor in endRuns() }
        }
        defer { endRuns() }
        await sync.flush()
    }

    private static func endRuns() {
        guard runsTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(runsTask)
        runsTask = .invalid
    }

    private static func end() {
        guard task != .invalid else { return }
        UIApplication.shared.endBackgroundTask(task)
        task = .invalid
    }
}
