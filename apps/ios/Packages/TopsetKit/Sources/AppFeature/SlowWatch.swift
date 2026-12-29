import Foundation
import Store
import Synchronization

/// Watches the main thread on every screen while the app is in use, so a
/// freeze or a choppy screen is known about wherever it happens, with nothing
/// for a new screen to add. A timed wait knows only about the taps it was
/// written for.
///
/// It costs two clock reads each time the main thread wakes, and sends one log
/// when the lifter leaves a screen.
@MainActor
final class SlowWatch {
    static let current = SlowWatch()
    /// The screen in use, for a report made off the main thread; nil while the app is out of sight.
    nonisolated static let onScreen = Mutex<String?>(nil)

    /// Where the lifter is, by names the code gives: a tab, and a sheet or cover over it.
    struct Place: Equatable {
        var tab: String
        var over: String?
    }

    /// The screen in use, or nil while the app is out of sight.
    private(set) var visit: ScreenVisit?
    private var place: Place?
    /// The page open inside the tab, under anything over it.
    private var page: String?
    private let clock: () -> ContinuousClock.Instant
    private lazy var mainThread = MainThreadWatch { [weak self] in
        ReturnWatch.current.wasBusy($0)
        self?.took($0)
    }

    init(clock: @escaping () -> ContinuousClock.Instant = { .now }) {
        self.clock = clock
    }

    /// How long the main thread has worked without a break, up to now.
    var busySoFar: Double { mainThread.soFar }

    /// The lifter is looking at `place`. Starts watching the first time.
    func look(at place: Place) {
        self.place = place
        mainThread.start()
        turnToTop()
    }

    /// A page opened inside the tab, or came back as the one over it closed.
    func opened(_ page: String) {
        self.page = page
        turnToTop()
    }

    /// Going back, the page below may already have opened.
    func closed(_ page: String) {
        guard self.page == page else { return }
        self.page = nil
        turnToTop()
    }

    /// The app is out of sight, where no lifter waits and iOS may hold it still.
    func lookAway() {
        place = nil
        endVisit()
    }

    /// Counts for whatever is on top from here on.
    private func turnToTop() {
        guard let place else { return }
        let screen = place.over ?? page ?? place.tab
        guard visit?.screen != screen else { return }
        endVisit()
        visit = ScreenVisit(screen: screen, began: clock())
        Self.onScreen.withLock { $0 = screen }
    }

    private func endVisit() {
        if let summary = visit?.summary(at: clock()) {
            Diagnostics.note(
                "screen left", area: "navigation", summary.merging(PhoneStrain.now) { mine, _ in mine }, isStep: false)
        }
        visit = nil
        Self.onScreen.withLock { $0 = nil }
    }

    /// The main thread was busy for `ms` in one go, so the screen stood still and no tap was heard.
    func took(_ ms: Double) {
        guard var visit else { return }
        visit.add(ms)
        self.visit = visit
        guard ms >= Budget.hang else { return }
        let freeze = visit.freeze(of: ms, at: clock())
        Task { await Diagnostics.froze(freeze, PhoneStrain.now) }
    }
}

/// How smoothly one screen ran while the lifter was on it.
struct ScreenVisit: Equatable {
    /// One frame on a 60 Hz iPhone: longer work than this shows a frame late.
    static let frame = 1000.0 / 60
    /// Where Apple starts calling a delay noticeable.
    static let noticeable = 50.0

    let screen: String
    let began: ContinuousClock.Instant
    private(set) var lateMs = 0.0
    private(set) var stutters = 0
    private(set) var longestMs = 0.0

    init(screen: String, began: ContinuousClock.Instant) {
        self.screen = screen
        self.began = began
    }

    mutating func add(_ ms: Double) {
        lateMs += max(0, ms - Self.frame)
        if ms >= Self.noticeable { stutters += 1 }
        longestMs = max(longestMs, ms)
    }

    /// A freeze that ended at `end`: whether the screen was still opening when it began, and how far into the visit.
    func freeze(of ms: Double, at end: ContinuousClock.Instant) -> Diagnostics.Freeze {
        let since = max(0, (end - began) / .milliseconds(1) - ms)
        return .init(on: screen, ms: ms, since: since)
    }

    /// What its log says, or nil for a screen only passed through.
    func summary(at end: ContinuousClock.Instant) -> [String: Diagnostics.Value]? {
        let seconds = (end - began) / .seconds(1)
        guard seconds >= 1 else { return nil }
        return [
            "screen": .name(screen), "seconds": .double(seconds), "stutters": .int(stutters),
            "longest_ms": .double(longestMs), "late_ms_per_second": .double(lateMs / seconds),
        ]
    }
}
