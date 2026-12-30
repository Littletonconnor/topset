import Foundation
import Store

/// Times what a lifter waits for when they open the app: from its first line
/// of code until Today has its answers on it. Once a launch, and only for one
/// somebody watched: iOS also starts Topset by itself, and what happens then
/// keeps nobody waiting.
@MainActor
final class LaunchWait {
    static let current = LaunchWait(firstOpen: CrashReporting.firstOpen)

    private let firstOpen: FirstOpen
    private var builtAt: Date?
    private var isOver = false {
        didSet { if isOver { letGo() } }
    }
    private var held: [CheckedContinuation<Void, Never>] = []
    /// What waits for launch goes ahead after this long, on a launch nobody watches to its end.
    private let patience: Duration

    init(firstOpen: FirstOpen, patience: Duration = .seconds(2)) {
        self.firstOpen = firstOpen
        self.patience = patience
    }

    /// Returns once Today is up, for work the lifter isn't waiting for: beside Today's own it held the screen back.
    func over() async {
        guard !isOver else { return }
        let limit = Task {
            try? await Task.sleep(for: patience)
            if !Task.isCancelled { letGo() }
        }
        await withCheckedContinuation { held.append($0) }
        limit.cancel()
    }

    private func letGo() {
        let waiting = held
        held = []
        for one in waiting { one.resume() }
    }

    /// The app has its database and services, and its first screen comes next.
    func appBuilt(at date: Date = .now) {
        builtAt = date
    }

    /// The lifter is waiting for something else now, or for nothing.
    func forget() {
        isOver = true
    }

    /// The app went out of sight. Before it was ever in sight, that is how a launch nobody asked for begins.
    func leave() {
        if firstOpen.openedAt != nil { forget() }
    }

    /// Today's answers are drawn. Logs the wait, and raises one over its budget.
    /// - Parameters:
    ///   - ready: when Today had them.
    ///   - took: how long Today worked on them, in milliseconds.
    func finish(at date: Date = .now, ready: Date, took: Double) {
        guard let ms = wait(endingAt: date) else { return }
        let steps = steps(endingAt: date, ready: ready, took: took)
        Diagnostics.timing(
            "launch finished", area: "launch", Wait(ms: ms, budget: Budget.launch, steps: steps), PhoneStrain.now)
    }

    /// Where the time went: the app's own start, iOS bringing it on screen, the tabs up to Today, Today's own answers,
    /// and drawing them.
    func steps(endingAt date: Date, ready: Date, took: Double) -> KeyValuePairs<StaticString, Double> {
        guard let builtAt, let openedAt = firstOpen.openedAt else { return [:] }
        // iOS may bring it on screen while the app is still being built.
        let shown = max(builtAt, openedAt)
        return [
            "app": builtAt.timeIntervalSince(firstOpen.launchedAt) * 1000,
            "system": shown.timeIntervalSince(builtAt) * 1000,
            "tabs": max(0, ready.timeIntervalSince(shown) * 1000 - took), "today": took,
            "drawn": date.timeIntervalSince(ready) * 1000,
        ]
    }

    /// The milliseconds waited, the first time it is asked for, or nil when nobody waited for this launch.
    func wait(endingAt date: Date) -> Double? {
        guard !isOver else { return nil }
        isOver = true
        // iOS brings an app somebody opened on screen as soon as it is built. A longer gap means it was
        // already running, unseen, when they did.
        guard let openedAt = firstOpen.openedAt, let builtAt, openedAt < builtAt.addingTimeInterval(1) else {
            return nil
        }
        return date.timeIntervalSince(firstOpen.launchedAt) * 1000
    }
}
