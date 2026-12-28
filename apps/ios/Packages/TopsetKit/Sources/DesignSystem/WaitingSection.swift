import SwiftUI

/// Waiting on you: everything that needs the lifter's answer, as a shelf of cards to swipe between the
/// week and Today's card, and what friends asked at the top of Friends. With nothing waiting it isn't there.
public struct WaitingSection: View {
    private let items: [WaitingItem]

    @Environment(\.skyTime) private var skyTime

    public init(items: [WaitingItem]) { self.items = items }

    public var body: some View {
        if !items.isEmpty {
            let light = TrailLight(at: skyTime ?? .now)
            TitledSection("Waiting on you") {
                CardShelf(items) { WaitingCard(item: $0, light: light) }
            }
        }
    }
}
