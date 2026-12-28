import DesignSystem
import SwiftUI

/// People in a list, a row each. In a card over a picture the list has only so much room: up to six
/// people all show, and more scroll, with the scroll bar in the card's margin, clear of the words.
struct PanelList<Rows: View>: View {
    let count: Int
    /// The least a row takes at the lifter's text size.
    let rowHeight: CGFloat
    let inPanel: Bool
    @ViewBuilder let rows: Rows

    var body: some View {
        if inPanel, let height = PanelRoom.height(count, rowHeight: rowHeight) {
            ScrollView { list.padding(.trailing, Space.s4) }
                .scrollIndicators(.visible)
                .frame(height: height)
                .padding(.trailing, -Space.s4)
        } else {
            list
        }
    }

    private var list: some View { VStack(spacing: 0) { rows } }
}

/// How much of a picture a list may take.
enum PanelRoom {
    /// Six rows at the standard text size.
    private static let most: CGFloat = 264

    /// How tall the list is when it has to scroll, or nil when everyone fits. It ends half way down a row,
    /// which shows that there are more.
    static func height(_ count: Int, rowHeight: CGFloat) -> CGFloat? {
        guard CGFloat(count) * rowHeight > most else { return nil }
        return ((most / rowHeight - 0.5).rounded(.down) + 0.5) * rowHeight
    }
}
