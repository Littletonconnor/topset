import SwiftUI

/// The trailing chevron on a row that opens something.
public struct Chevron: View {
    public init() {}

    public var body: some View {
        Image(glyph: "chevron.right")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Palette.ink3)
            .accessibilityHidden(true)
    }
}
