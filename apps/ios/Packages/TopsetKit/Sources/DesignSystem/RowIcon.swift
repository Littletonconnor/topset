import SwiftUI

/// The icon at the start of a settings row: Topset's glyph in secondary
/// ink with no tile behind it, or in blue for the row that matters most.
/// It keeps a 30 pt column so row titles line up down a list.
public struct RowIcon: View {
    private let systemImage: String
    private let prominent: Bool
    private let tint: Color?

    /// - Parameter tint: a data colour for a row about that data, such as
    ///   `Palette.dataBody` for Body.
    public init(_ systemImage: String, prominent: Bool = false, tint: Color? = nil) {
        self.systemImage = systemImage
        self.prominent = prominent
        self.tint = tint
    }

    public var body: some View {
        Image(glyph: systemImage)
            .font(.topsetGlyphRow)
            .foregroundStyle(tint ?? (prominent ? Palette.accentText : Palette.ink2))
            .frame(width: 30, height: 30)
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        RowIcon("scalemass")
        RowIcon("sparkles", prominent: true)
    }
    .padding()
    .background(Palette.bg)
}
