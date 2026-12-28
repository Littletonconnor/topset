import SwiftUI

/// Cards to swipe through, each as tall as the one with the most words. The
/// next card shows at the edge, and the only one fills the page.
public struct CardShelf<Item: Identifiable, Card: View>: View {
    private let items: [Item]
    private let width: CGFloat
    private let card: (Item) -> Card

    /// - Parameter width: narrow enough that the next card shows at the edge.
    public init(_ items: [Item], width: CGFloat = 312, @ViewBuilder card: @escaping (Item) -> Card) {
        self.items = items
        self.width = width
        self.card = card
    }

    public var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: Space.s3) {
                ForEach(items) { item in
                    card(item)
                        .containerRelativeFrame(.horizontal) { [count = items.count, width] page, _ in
                            ShelfWidth.card(of: count, page: page, most: width)
                        }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
    }
}

/// How wide each card on a shelf is.
enum ShelfWidth {
    /// The page for the only card, and at most `most` for several.
    static func card(of count: Int, page: CGFloat, most: CGFloat) -> CGFloat {
        count == 1 ? page : min(page, most)
    }
}

#Preview {
    CardShelf(StackedDay.few) { day in
        Card { Text(verbatim: "Day \(day.id)") }
    }
    .padding()
    .background(Palette.bg)
}

private struct StackedDay: Identifiable {
    static let few = (1...3).map(StackedDay.init)
    let id: Int
}
