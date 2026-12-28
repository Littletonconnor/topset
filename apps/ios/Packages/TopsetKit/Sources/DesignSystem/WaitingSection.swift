import SwiftUI

/// Waiting on you: everything that needs the lifter's answer, as a shelf of cards to swipe
/// under Today's card, and what friends asked at the top of Friends. The next card shows at the
/// edge, and the only one fills the page. With nothing waiting it isn't there.
public struct WaitingSection: View {
    private let items: [WaitingItem]

    @Environment(\.skyTime) private var skyTime

    /// Narrow enough that the next card shows at the edge.
    private static let width: CGFloat = 312

    public init(items: [WaitingItem]) { self.items = items }

    public var body: some View {
        if !items.isEmpty {
            let light = TrailLight(at: skyTime ?? .now)
            TitledSection("Waiting on you") {
                ScrollView(.horizontal) {
                    HStack(spacing: Space.s3) {
                        ForEach(items) { item in
                            WaitingCard(item: item, light: light)
                                .containerRelativeFrame(.horizontal) { page, _ in
                                    Self.width(of: items.count, page: page)
                                }
                        }
                    }
                    // Every card is as tall as the one with the most words.
                    .fixedSize(horizontal: false, vertical: true)
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
                .scrollIndicators(.hidden)
                .scrollClipDisabled()
            }
        }
    }

    /// How wide each card is: the page for the only one, and less for several.
    nonisolated static func width(of count: Int, page: CGFloat) -> CGFloat {
        count == 1 ? page : min(page, width)
    }
}
