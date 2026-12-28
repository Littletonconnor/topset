import SwiftUI

/// Something set down on a block or a shelf as its picture comes on screen: it drops the last of the way, slow then faster.
public struct SetDown<Content: View>: View {
    private let place: Int
    private let count: Int
    private let content: Content

    /// How far over its place it starts.
    private static var drop: CGFloat { 34 }

    /// - Parameters:
    ///   - place: its turn, 0 for the first one down.
    ///   - count: how many are set down one after another.
    public init(_ place: Int = 0, of count: Int = 1, @ViewBuilder content: () -> Content) {
        self.place = place
        self.count = count
        self.content = content()
    }

    public var body: some View {
        Arriving { progress in
            let share = Turns.share(place, of: count, at: progress)
            content
                .offset(y: -Self.drop * LoadChange.height(falling: share))
                .opacity(min(1, share * 3))
        }
    }
}
