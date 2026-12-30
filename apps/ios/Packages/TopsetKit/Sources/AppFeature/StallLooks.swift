import Foundation
import Store
import Synchronization

/// Looks at what the main thread is doing all through a freeze, so its report says what held the screen.
///
/// A thread of its own sleeps until the main thread wakes, and looks only once one turn has gone on for longer than a
/// smooth screen's ever does. While the app is still it does nothing.
nonisolated final class StallLooks: Sendable {
    static let current = StallLooks()

    /// One turn of the main thread that went on too long.
    struct Stall {
        let began: ContinuousClock.Instant
        /// Nil while it goes on.
        var ended: ContinuousClock.Instant?
        var looks: [[UInt]] = []
    }

    /// How long a turn goes on before the first look, and between looks, in milliseconds.
    private static let patience = 50.0
    private static let pace = 10.0
    /// Three seconds of one freeze say what it was.
    private static let mostLooks = 300
    /// How much is kept, for reports made a little after.
    private static let kept = 20

    /// When the turn going on began, on the phone's own clock in nanoseconds; 0 between turns.
    private let turn = Atomic<UInt64>(0)
    /// Whether the thread is asleep until the next turn.
    private let isAsleep = Atomic<Bool>(false)
    private let hasStarted = Atomic<Bool>(false)
    private let wake = DispatchSemaphore(value: 0)
    private let stalls = Mutex<[Stall]>([])

    /// Called on the main thread, whose turn is already going on.
    @MainActor
    func start() {
        let main = MainStack()
        start { main.read() }
    }

    /// - Parameter look: says which calls the main thread is in, outermost first.
    func start(_ look: @escaping @Sendable () -> [UInt]) {
        guard !hasStarted.exchange(true, ordering: .relaxed) else { return }
        turnBegan()
        let thread = Thread { [self] in while true { watch(look) } }
        thread.name = "app.topset.stall-looks"
        thread.qualityOfService = .userInteractive
        thread.start()
    }

    func turnBegan() {
        turn.store(DispatchTime.now().uptimeNanoseconds, ordering: .sequentiallyConsistent)
        if isAsleep.exchange(false, ordering: .sequentiallyConsistent) { wake.signal() }
    }

    func turnEnded() { turn.store(0, ordering: .sequentiallyConsistent) }

    /// What the main thread was found doing during `moment`, in every long turn that touched it.
    func looks(during moment: ClosedRange<ContinuousClock.Instant>) -> [[UInt]] {
        stalls.withLock { stalls in
            stalls.filter { $0.began <= moment.upperBound && ($0.ended ?? .now) >= moment.lowerBound }.flatMap(\.looks)
        }
    }

    private func watch(_ look: () -> [UInt]) {
        let began = turn.load(ordering: .sequentiallyConsistent)
        guard began != 0 else { return sleepUntilATurn() }
        let age = Double(DispatchTime.now().uptimeNanoseconds - min(began, DispatchTime.now().uptimeNanoseconds)) / 1e6
        guard age >= Self.patience else { return Self.pause(Self.patience - age) }
        var count = 0
        while turn.load(ordering: .relaxed) == began {
            guard count < Self.mostLooks else {
                Self.pause(Self.patience)
                continue
            }
            let calls = look()
            // A turn that ended meanwhile was not seen: this look is at whatever came after.
            guard turn.load(ordering: .sequentiallyConsistent) == began else { break }
            keep(calls, isFirst: count == 0, age: age)
            count += 1
            Self.pause(Self.pace)
        }
        if count > 0 { stalls.withLock { $0[$0.count - 1].ended = .now } }
    }

    private func keep(_ calls: [UInt], isFirst: Bool, age: Double) {
        stalls.withLock { stalls in
            if isFirst {
                if stalls.count == Self.kept { stalls.removeFirst() }
                stalls.append(Stall(began: .now - .milliseconds(age)))
            }
            stalls[stalls.count - 1].looks.append(calls)
        }
    }

    private func sleepUntilATurn() {
        isAsleep.store(true, ordering: .sequentiallyConsistent)
        // A turn may have begun just before. Whoever takes the flag back decides whether there is a signal to wait for.
        let hasBegun = turn.load(ordering: .sequentiallyConsistent) != 0
        if hasBegun, isAsleep.exchange(false, ordering: .sequentiallyConsistent) { return }
        wake.wait()
    }

    private static func pause(_ milliseconds: Double) { usleep(UInt32(max(0, milliseconds) * 1000)) }
}
