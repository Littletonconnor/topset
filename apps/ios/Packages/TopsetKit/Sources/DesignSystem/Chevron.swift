import SwiftUI
import UIKit

/// The trailing chevron on a row that opens something.
public struct Chevron: View {
    private let color: Color

    public init() { color = Palette.ink3 }

    /// On a picture, in the ink of its words.
    public init(on light: TrailLight) { color = light.ink.opacity(0.7) }

    /// On a picture's dark ground, beside white words.
    public static var onGround: some View { Self(color: .white.opacity(0.7)) }

    /// In a list whose other rows are links, which draw iOS's own fainter one.
    public static var likeLinks: some View {
        Self(color: Color(uiColor: .tertiaryLabel)).padding(.trailing, 2)
    }

    private init(color: Color) { self.color = color }

    public var body: some View {
        Image(systemName: "chevron.right")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(color)
            .accessibilityHidden(true)
    }
}
