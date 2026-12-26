import DesignSystem
import SwiftUI

/// Where the live workout's pager really rests, read off its scroll view. A
/// class, so a moving page redraws nothing.
@MainActor
final class PagerPlace {
    /// The page nearest the screen, from 0; nil before it is laid out.
    var page: Int?
    /// No finger on it and no slide running.
    var isStill = true

    /// Resting on another page than `index`.
    func isAway(from index: Int) -> Bool { isStill && page.map { $0 != index } ?? false }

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
