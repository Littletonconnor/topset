import SwiftUI

/// The Stack app icon drawn in code: three rounded bars on a black tile, the
/// top one volt. Used beside the wordmark, where an image asset would not
/// scale cleanly from 24 to 120 points.
public struct StackMark: View {
    private let size: CGFloat

    public init(size: CGFloat) {
        self.size = size
    }

    public var body: some View {
        VStack(spacing: size * 0.05) {
            bar(width: 0.28, fill: Palette.accent)
            bar(width: 0.44, fill: Self.bar)
            bar(width: 0.60, fill: Self.bar)
        }
        .frame(width: size, height: size)
        .background(
            LinearGradient(colors: [Self.tileTop, .black], startPoint: .top, endPoint: .bottom),
            in: .rect(cornerRadius: size * 0.2237, style: .continuous)
        )
        .accessibilityHidden(true)
    }

    private func bar(width: CGFloat, fill: Color) -> some View {
        Capsule().fill(fill).frame(width: size * width, height: size * 0.13)
    }

    /// The icon is the same in both themes, like the Home Screen icon.
    private static let bar = Color(uiColor: UIColor(hex: 0xE8E8EA, alpha: 1))
    private static let tileTop = Color(uiColor: UIColor(hex: 0x1C1C1E, alpha: 1))
}

#Preview {
    HStack(spacing: Space.s4) {
        StackMark(size: 30)
        StackMark(size: 64)
        StackMark(size: 112)
    }
    .padding()
    .background(Palette.bg)
}
