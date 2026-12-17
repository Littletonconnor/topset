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
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: width, height: 852))
            window.rootViewController = host
            window.makeKeyAndVisible()
            // Home builds its data off the main actor, then draws every part.
            try await Task.sleep(for: .seconds(3))
            host.view.layoutIfNeeded()
            let pages = Self.scrollViews(in: host.view).filter { $0.bounds.width >= width - 1 }
            #expect(!pages.isEmpty)
            for page in pages {
                #expect(
                    page.contentSize.width <= page.bounds.width + 0.5,
                    "Home is \(page.contentSize.width) pt wide on a \(width) pt phone at \(text)")
            }
            window.isHidden = true
        }

        private static func scrollViews(in view: UIView) -> [UIScrollView] {
            view.subviews.flatMap { child in
                (child as? UIScrollView).map { [$0] + scrollViews(in: child) } ?? scrollViews(in: child)
            }
        }
    }
#endif
