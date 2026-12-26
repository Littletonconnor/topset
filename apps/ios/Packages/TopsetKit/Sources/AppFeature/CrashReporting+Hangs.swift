import Foundation
import Sentry
import Synchronization
import UIKit

extension CrashReporting {
    /// Keeps app hangs out of reports until Topset first comes on screen.
    /// iOS also starts Topset with nobody looking, as when Health hands over a
    /// run, and drawing the first screen there can take seconds no lifter waits
    /// through. The SDK reported one as a hang on screen. Once Topset has been
    /// on screen, the SDK follows it leaving and coming back.
    static func reportHangsOnceOnScreen() {
        SentrySDK.pauseAppHangTracking()
        firstOpen.start { SentrySDK.resumeAppHangTracking() }
    }

    private static let firstOpen = FirstOpen()
}

/// Calls back the first time the app comes on screen. The notification is
/// handled as it is posted: a task would wait for the main thread, and miss
/// the hang holding it.
nonisolated final class FirstOpen: NSObject, Sendable {
    private let onOpen = Mutex<(@Sendable () -> Void)?>(nil)
    private let center: NotificationCenter

    init(center: NotificationCenter = .default) {
        self.center = center
        super.init()
    }

    @MainActor
    func start(_ onOpen: @escaping @Sendable () -> Void) {
        self.onOpen.withLock { $0 = onOpen }
        center.addObserver(
            self, selector: #selector(opened), name: UIApplication.willEnterForegroundNotification, object: nil)
    }

    @objc private func opened() {
        center.removeObserver(self)
        let call = onOpen.withLock { held in
            defer { held = nil }
            return held
        }
        call?()
    }
}
