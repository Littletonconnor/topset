import SwiftUI

extension View {
    /// Lets the cards in this scroll view swipe like list rows, as Mail and
    /// Reminders do: one open at a time, closed again by a scroll or a tap
    /// elsewhere. iOS 27 and later; on iOS 26 the cards keep their long-press menus.
    @ViewBuilder
    public func swipeContainer() -> some View {
        if #available(iOS 27, *) {
            swipeActionsContainer()
        } else {
            self
        }
    }
}
