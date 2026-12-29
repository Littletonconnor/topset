import Foundation
import QuartzCore

/// Times each turn of the main run loop, from waking to going back to
/// sleep: the main thread's work for one event, such as a tap, with the
/// view updates and the render commit it caused. `SlowWatch` finds the turns a
/// lifter felt, and the performance tests read them through `PerfProbe`.
/// The observer is on the main run loop, so it only ever calls back on the main thread.
final class MainThreadWatch {
    private let onTurn: (Double) -> Void
    private var woke: CFTimeInterval?
    private var observer: CFRunLoopObserver?

    /// - Parameter onTurn: told how many milliseconds each turn took, on the main thread.
    init(onTurn: @escaping (Double) -> Void) {
        self.onTurn = onTurn
    }

    func start() {
        guard observer == nil else { return }
        let activities = CFRunLoopActivity.afterWaiting.rawValue | CFRunLoopActivity.beforeWaiting.rawValue
        // The last observer to run before sleeping, so the render commit is inside the turn.
        let observer = CFRunLoopObserverCreateWithHandler(nil, activities, true, CFIndex.max) {
            [weak self] _, activity in
            self?.note(activity)
        }
        CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
        self.observer = observer
    }

    /// How long the turn going on now has taken, in milliseconds; 0 between turns.
    var soFar: Double { woke.map { (CACurrentMediaTime() - $0) * 1000 } ?? 0 }

    private func note(_ activity: CFRunLoopActivity) {
        let now = CACurrentMediaTime()
        if activity == .afterWaiting {
            woke = now
            return
        }
        guard let woke else { return }
        self.woke = nil
        onTurn((now - woke) * 1000)
    }
}
