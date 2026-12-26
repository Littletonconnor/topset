import DesignSystem
import SwiftUI

/// Where the live workout's pager really rests, read off its scroll view. A
/// class, so a moving page redraws nothing.
@MainActor
final class PagerPlace {
    /// The page nearest the screen, from 0; nil before it is laid out.
    var page: Int?
    /// No finger on it and no slide running.
    private(set) var isStill = true
    /// The lifter has moved it by hand since the lift on screen last changed.
    private(set) var isSwiped = false

    /// Another lift was asked for: from here on, a swipe is the lifter's own.
    func startFollowing() { isSwiped = false }

    func moved(_ phase: ScrollPhase) {
        isStill = phase == .idle
        if phase == .interacting { isSwiped = true }
    }

    /// Left resting on another page than `index`, and not by the lifter's own swipe.
    func isAway(from index: Int) -> Bool { isStill && !isSwiped && page.map { $0 != index } ?? false }

    /// The page a scroll view's offset shows, one container wide each inside its insets.
    nonisolated static func page(_ geometry: ScrollGeometry) -> Int? {
        let insets = geometry.contentInsets
        return page(
            offset: geometry.contentOffset.x + insets.leading,
            width: geometry.containerSize.width - insets.leading - insets.trailing)
    }

    nonisolated static func page(offset: CGFloat, width: CGFloat) -> Int? {
        width > 0 ? Int((offset / width).rounded()) : nil
    }
}
