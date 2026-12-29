import SwiftUI

/// A page opened inside a tab: its wait is measured, and a freeze on it is reported by this name.
public enum TimedPage: String, Sendable {
    case friend, leaderboard, challenge, lift, cardio
    // Friends.
    case friends, allFriends, friendWorkout, friendWorkouts, friendLifts, friendLift, theirFriends, trail, together
    case automaticChallenges, automaticChallenge, pastChallenges, trophies, record, latestBests, beside
    // Today and History.
    case calendar, importedNames, recap, firstMonth, liftSearch
    // Train and You.
    case plan, trainPage, settings
}

/// Who hears how long a page took to open, and which one is open. The app sets it once, over its tabs.
public struct PageTimer {
    let shown: @MainActor (TimedPage, Duration) -> Void
    let opened: @MainActor (TimedPage) -> Void
    let closed: @MainActor (TimedPage) -> Void
    /// Today has its answers for the first time since the app opened, this many milliseconds after it was made.
    public let todayReady: @MainActor (Double) -> Void

    public init(
        shown: @escaping @MainActor (TimedPage, Duration) -> Void, opened: @escaping @MainActor (TimedPage) -> Void,
        closed: @escaping @MainActor (TimedPage) -> Void, todayReady: @escaping @MainActor (Double) -> Void
    ) {
        self.shown = shown
        self.opened = opened
        self.closed = closed
        self.todayReady = todayReady
    }
}

extension EnvironmentValues {
    @Entry public var pageTimer: PageTimer?
}

extension View {
    /// Measures this page from the moment it is made until its first screen is drawn. Goes on the
    /// page where it is pushed, not inside it, so what the page reads as it is built counts too.
    public func timed(as page: TimedPage) -> some View { modifier(PageTiming(page: page)) }
}

private struct PageTiming: ViewModifier {
    let page: TimedPage
    @State private var began = ContinuousClock.now
    /// Coming back to a page isn't opening it.
    @State private var isShown = false
    @Environment(\.pageTimer) private var timer

    func body(content: Content) -> some View {
        content
            .onAppear {
                timer?.opened(page)
                guard !isShown else { return }
                isShown = true
                // The next turn of the main thread comes once the page's first screen is built and drawn.
                Task { timer?.shown(page, .now - began) }
            }
            .onDisappear { timer?.closed(page) }
    }
}
