import Store
import UIKit

/// Asks iOS for a few seconds after the app leaves the screen, so the pass
/// that starts then can finish. Without it the app is suspended mid-request
/// and the change waits until the lifter opens Topset again.
@MainActor
enum BackgroundSync {
    private static var task: UIBackgroundTaskIdentifier = .invalid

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

    private static func end() {
        guard task != .invalid else { return }
        UIApplication.shared.endBackgroundTask(task)
        task = .invalid
    }
}
