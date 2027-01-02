#if canImport(UIKit)
    import Foundation
    import Store
    import SwiftData
    import SwiftUI
    import Testing
    import UIKit

    @testable import Home

    /// Home scrolls up and down only. A part wider than the phone lets the
    /// whole page slide left and right under the lifter's thumb.
    @MainActor
    @Suite("Home screen")
    struct HomeScreenTests {
        private static var shown: [UIWindow] = []

        @Test(
            "the page is never wider than the phone",
            arguments: [
                (375.0, DynamicTypeSize.large), (393.0, .large), (440.0, .large), (393.0, .xxxLarge),
                (393.0, .accessibility3),
            ])
        func fitsTheWidth(width: Double, text: DynamicTypeSize) async throws {
            let container = try TopsetStore.makeContainer(inMemory: true)
            DemoSeed.apply("week3", to: container.mainContext)
            let host = UIHostingController(
                rootView: HomeScreen(onRoute: { _ in }).modelContainer(container).environment(\.dynamicTypeSize, text))
            // Package tests run with no app scene, so `UIWindow(windowScene:)` has
            // nothing to take, and iOS 26 deprecates `UIWindow(frame:)`. A plain
            // NSObject init gives a scene-less window the same way. The tests run
            // without a booted simulator, where a window can be shown but not
            // made key, hidden or let go of: each of those asks a service that
            // isn't running and ends the process. So it stays, emptied.
            let made = (UIWindow.self as NSObject.Type).init()
            let window = try #require(made as? UIWindow)
            window.frame = CGRect(x: 0, y: 0, width: width, height: 852)
            window.rootViewController = host
            Self.shown.append(window)
            defer { window.rootViewController = nil }
            window.isHidden = false
            host.view.frame = window.bounds
            // Home starts with only its title, builds its data off the main actor,
            // then draws its cards. Check only once the page has grown, so a slow
            // runner never passes on a page that is still empty. It waits by turns on
            // the main actor, not by the clock: the tests that fill a year of workouts
            // hold the main actor for 15 seconds at a time, and Home can't draw meanwhile.
            let empty = Self.height(of: host.view)
            var turns = 0
            while Self.height(of: host.view) < empty + 100, turns < 750 {
                turns += 1
                Self.turnRunLoop()
                try await Task.sleep(for: .milliseconds(20))
            }
            let built = Self.height(of: host.view)
            try #require(
                built >= empty + 100,
                "Home never drew its cards on a \(width) pt phone at \(text): \(empty) pt tall at first, \(built) pt after \(turns) turns"
            )
            // Let the last cards settle before measuring them.
            Self.turnRunLoop()
            host.view.layoutIfNeeded()
            let pages = Self.scrollViews(in: host.view).filter { $0.bounds.width >= width - 1 }
            #expect(!pages.isEmpty)
            for page in pages {
                #expect(
                    page.contentSize.width <= page.bounds.width + 0.5,
                    "Home is \(page.contentSize.width) pt wide on a \(width) pt phone at \(text)")
            }
        }

        /// How tall Home's page is: its scroll view's content, after a layout pass.
        private static func height(of view: UIView) -> CGFloat {
            view.layoutIfNeeded()
            return scrollViews(in: view).map(\.contentSize.height).max() ?? 0
        }

        /// Lets UIKit and SwiftUI run their pending updates: appearing views start
        /// their tasks and new state is drawn. Package tests have no app run loop.
        private static func turnRunLoop() {
            RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
        }

        private static func scrollViews(in view: UIView) -> [UIScrollView] {
            view.subviews.flatMap { child in
                (child as? UIScrollView).map { [$0] + scrollViews(in: child) } ?? scrollViews(in: child)
            }
        }
    }
#endif
