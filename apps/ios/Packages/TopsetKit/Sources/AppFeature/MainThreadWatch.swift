import Foundation
import QuartzCore

/// Times each turn of the main run loop, from waking to going back to
/// sleep: the main thread's work for one event, such as a tap, with the
/// view updates and the render commit it caused. `SlowWatch` finds the turns a
/// lifter felt, and the performance tests read them through `PerfProbe`.
/// The observer is on the main run loop, so it only ever calls back on the main thread.
final class MainThreadWatch {
    /// How long a turn took, and how much of it the thread was working rather than waiting, in milliseconds.
    typealias Turn = (ms: Double, worked: Double)

    private let onTurn: (Turn) -> Void
    private let looks: StallLooks?
    private var woke: CFTimeInterval?
    private var workedBefore = 0.0
    private var observer: CFRunLoopObserver?

    /// - Parameters:
    ///   - looks: told when each turn begins and ends, to look into the long ones.
    ///   - onTurn: told how long each turn took, on the main thread.
    init(looks: StallLooks? = nil, onTurn: @escaping (Turn) -> Void) {
        self.looks = looks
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
            workedBefore = Self.worked()
            looks?.turnBegan()
            return
        }
        looks?.turnEnded()
        guard let woke else { return }
        self.woke = nil
        onTurn(((now - woke) * 1000, Self.worked() - workedBefore))
    }

    /// How long this thread has run on a processor since it began, in milliseconds.
    private static func worked() -> Double {
        var time = timespec()
        clock_gettime(CLOCK_THREAD_CPUTIME_ID, &time)
        return Double(time.tv_sec) * 1000 + Double(time.tv_nsec) / 1e6
    }
}
