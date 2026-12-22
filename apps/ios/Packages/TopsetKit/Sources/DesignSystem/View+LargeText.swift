import SwiftUI

extension View {
    /// Holds text to `count` lines so rows keep one height, and lets it wrap
    /// in full at the accessibility text sizes, where one line cuts a name
    /// down to a few letters.
    public func maxLines(_ count: Int) -> some View {
        modifier(MaxLines(count: count))
    }

    /// For a symbol or an initial drawn in a tile or a circle of a fixed
    /// size: it stops growing at the largest standard text size, so it never
    /// spills out of its shape or over the words beside it.
    public func inFixedShape() -> some View {
        dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

private struct MaxLines: ViewModifier {
    let count: Int
    @Environment(\.dynamicTypeSize) private var typeSize

    func body(content: Content) -> some View {
        content.lineLimit(typeSize.isAccessibilitySize ? nil : count)
    }
}
