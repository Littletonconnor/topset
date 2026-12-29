import SwiftUI

/// Waiting on you: everything that needs the lifter's answer, as a shelf of cards to swipe between the
/// week and Today's card, and what friends asked at the top of Friends. ✕ on a card takes it away without an
/// answer. With nothing waiting it isn't there.
public struct WaitingSection: View {
    private let items: [WaitingItem]
    private let onHide: (WaitingItem) -> Void

    @Environment(\.skyTime) private var skyTime

    /// - Parameter onHide: keeps the card away and offers Undo.
    public init(items: [WaitingItem], onHide: @escaping (WaitingItem) -> Void) {
        self.items = items
        self.onHide = onHide
    }

    public var body: some View {
        if !items.isEmpty {
            let light = TrailLight(at: skyTime ?? .now)
            TitledSection("Waiting on you") {
                CardShelf(items) { item in
                    WaitingCard(item: item, light: light) {
                        // Hidden is read: what a card only tells the lifter goes on as it says.
                        item.onSeen?()
                        onHide(item)
                    }
                }
            }
        }
    }
}
