import SwiftUI

/// The small tile at the start of a settings row: an SF Symbol in accent
/// text on the control fill, or on volt for the row that matters most.
public struct RowIcon: View {
    private let systemImage: String
    private let prominent: Bool

    public init(_ systemImage: String, prominent: Bool = false) {
        self.systemImage = systemImage
        self.prominent = prominent
    }

    public var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(prominent ? Palette.onAccent : Palette.accentText)
            .frame(width: 30, height: 30)
            .background(prominent ? Palette.accent : Palette.fillControl, in: .rect(cornerRadius: Radius.xs))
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
