import Foundation
import Store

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
    private let mainThread: MainThreadWatch

    init(clock: @escaping () -> ContinuousClock.Instant = { .now }) {
        self.clock = clock
        mainThread = MainThreadWatch { SlowWatch.current.took($0) }
    }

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
    }

    private func endVisit() {
        if let summary = visit?.summary(at: clock()) {
            Diagnostics.note(
                "screen left", area: "navigation", summary.merging(PhoneStrain.now) { mine, _ in mine }, isStep: false)
        }
        visit = nil
    }

    /// The main thread was busy for `ms` in one go, so the screen stood still and no tap was heard.
    func took(_ ms: Double) {
        guard var visit else { return }
        visit.add(ms)
        self.visit = visit
        guard ms >= Budget.hang else { return }
        let screen = visit.screen
        // From here on the SDK reports it itself, with the code that was running.
        let hasOwnReport = ms >= CrashReporting.hangSeconds * 1000
        Task {
            await Diagnostics.froze(.init(on: screen, ms: ms, hasOwnReport: hasOwnReport), PhoneStrain.now)
        }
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
