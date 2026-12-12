import Foundation
import QuartzCore

#if DEBUG
    /// Times each turn of the main run loop, from waking to going back to
    /// sleep: the main thread's work for one event, such as a tap, with the
    /// view updates and the render commit it caused. Only turns of 2 ms or
    /// more are kept, stamped with the wall clock so a test can pick its own.
    /// Not tied to the main actor: the run loop calls it on the main thread
    /// without saying so, and `PerfProbe` reads it there.
    nonisolated final class MainThreadWatch {
        private(set) var busy: [[Double]] = []
        private var woke: CFTimeInterval?
        private var observer: CFRunLoopObserver?

        func start() {
            let activities = CFRunLoopActivity.afterWaiting.rawValue | CFRunLoopActivity.beforeWaiting.rawValue
            // The last observer to run before sleeping, so the render commit is inside the turn.
            let observer = CFRunLoopObserverCreateWithHandler(nil, activities, true, CFIndex.max) {
                [weak self] _, activity in
                self?.note(activity)
            }
            CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
            self.observer = observer
        }

        private func note(_ activity: CFRunLoopActivity) {
            let now = CACurrentMediaTime()
            if activity == .afterWaiting {
                woke = now
                return
            }
            guard let woke else { return }
            self.woke = nil
            let milliseconds = (now - woke) * 1000
            guard milliseconds >= 2 else { return }
            busy.append([Date().timeIntervalSince1970, milliseconds])
            if busy.count > 2000 { busy.removeFirst(busy.count - 2000) }
        }
    }
#endif
