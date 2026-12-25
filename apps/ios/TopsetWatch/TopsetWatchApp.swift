import SwiftUI
import Watch

/// The Apple Watch app. Its screens live in TopsetKit's Watch target.
@main
struct TopsetWatchApp: App {
    @WKApplicationDelegateAdaptor private var delegate: WatchDelegate

    var body: some Scene {
        WindowGroup {
            WatchRoot(model: delegate.model)
        }
    }
}
