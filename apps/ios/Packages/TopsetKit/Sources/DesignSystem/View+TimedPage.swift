import SwiftUI

/// A page opened inside a tab whose wait is measured: the ones that read a lot to draw.
public enum TimedPage: String, Sendable {
    case friend, leaderboard, challenge, lift, cardio
}

/// Who hears how long a page took to open. The app sets it once, over its tabs.
public struct PageTimer {
    let shown: (TimedPage, Duration) -> Void

    public init(shown: @escaping (TimedPage, Duration) -> Void) { self.shown = shown }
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
        content.onAppear {
            guard !isShown else { return }
            isShown = true
            // The next turn of the main thread comes once the page's first screen is built and drawn.
            Task { timer?.shown(page, .now - began) }
        }
    }
}
