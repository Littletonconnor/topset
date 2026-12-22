import SwiftUI

extension View {
    /// Holds text to `count` lines so rows keep one height, and lets it wrap
    /// in full at the accessibility text sizes, where one line cuts a name
    /// down to a few letters.
    public func maxLines(_ count: Int) -> some View {
        modifier(MaxLines(count: count))
    }

    /// For words held in a fixed size: a symbol in a tile, a chart's axis, a
    /// dock over the page. They stop growing at the largest standard text
    /// size, so they never spill out, run into each other or hide the page.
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
