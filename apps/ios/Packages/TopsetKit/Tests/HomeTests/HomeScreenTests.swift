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
            // Package tests run with no app scene, so `UIWindow(windowScene:)` has
            // nothing to take, and iOS 26 deprecates `UIWindow(frame:)`. A plain
            // NSObject init gives a scene-less window the same way.
            let made = (UIWindow.self as NSObject.Type).init()
            let window = try #require(made as? UIWindow)
            window.frame = CGRect(x: 0, y: 0, width: width, height: 852)
            window.rootViewController = host
            window.makeKeyAndVisible()
            // Home builds its data off the main actor, then draws every part, the
            // week card first. Check only once it is there, so a slow runner never
            // passes on a page that is still empty.
            let deadline = ContinuousClock.now + .seconds(10)
            while !Self.isBuilt(host.view), ContinuousClock.now < deadline {
                try await Task.sleep(for: .milliseconds(20))
            }
            try #require(Self.isBuilt(host.view), "Home never drew its week card on a \(width) pt phone at \(text)")
            let pages = Self.scrollViews(in: host.view).filter { $0.bounds.width >= width - 1 }
            #expect(!pages.isEmpty)
            for page in pages {
                #expect(
                    page.contentSize.width <= page.bounds.width + 0.5,
                    "Home is \(page.contentSize.width) pt wide on a \(width) pt phone at \(text)")
            }
            // Every part sits inside the phone's edges, so none is cut off either.
            for element in Self.elements(in: host.view) {
                let frame = element.accessibilityFrame
                guard frame.width > 0, frame.height > 0, frame.maxY > 0, frame.minY < 852 else { continue }
                #expect(
                    frame.minX >= -0.5 && frame.maxX <= width + 0.5,
                    "\(element.accessibilityLabel ?? "?") runs past the edge: \(frame) on a \(width) pt phone at \(text)"
                )
            }
            window.isHidden = true
        }

        /// Home has drawn its data: the week card, which opens History, is on screen.
        private static func isBuilt(_ view: UIView) -> Bool {
            view.layoutIfNeeded()
            return elements(in: view).contains { $0.accessibilityHint == "Opens History" }
        }

        /// What VoiceOver reads on screen, each with its frame.
        private static func elements(in root: NSObject, depth: Int = 0) -> [NSObject] {
            guard depth < 40 else { return [] }
            var children: [NSObject] = []
            if let view = root as? UIView { children += view.subviews }
            if let listed = root.accessibilityElements as? [NSObject] {
                children += listed
            } else {
                let count = root.accessibilityElementCount()
                if count != NSNotFound, count > 0 {
                    children += (0..<count).compactMap { root.accessibilityElement(at: $0) as? NSObject }
                }
            }
            let own = root.isAccessibilityElement ? [root] : []
            return own + children.flatMap { elements(in: $0, depth: depth + 1) }
        }

        private static func scrollViews(in view: UIView) -> [UIScrollView] {
            view.subviews.flatMap { child in
                (child as? UIScrollView).map { [$0] + scrollViews(in: child) } ?? scrollViews(in: child)
            }
        }
    }
#endif
