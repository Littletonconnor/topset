import SwiftUI

/// A trophy as a plate off the bar, seen face on: rubber in its own colour
/// with a rim, and its symbol where the hub would be. Never gold, which is a
/// new best's. It says nothing to VoiceOver: its name beside it does.
public struct TrophyPlate: View {
    private let symbol: String
    private let color: PlateColor
    private let size: CGFloat

    public init(_ symbol: String, color: PlateColor, size: CGFloat) {
        self.symbol = symbol
        self.color = color
        self.size = size
    }

    public var body: some View {
        ZStack {
            Circle().fill(color.fill)
            // Light from above, as on the bar.
            Circle().fill(
                LinearGradient(
                    colors: [.white.opacity(0.28), .clear, .black.opacity(0.28)], startPoint: .topLeading,
                    endPoint: .bottomTrailing))
            Circle().strokeBorder(.black.opacity(0.22), lineWidth: size * 0.02)
            Circle().inset(by: size * 0.09).strokeBorder(.black.opacity(0.2), lineWidth: size * 0.018)
            Circle().inset(by: size * 0.105).strokeBorder(.white.opacity(0.22), lineWidth: size * 0.012)
            // Padded, not inset: a filled inset circle draws as a square beside the plate.
            Circle()
                .fill(
                    LinearGradient(
                        colors: [.black.opacity(0.18), .white.opacity(0.14)], startPoint: .topLeading,
                        endPoint: .bottomTrailing)
                )
                .padding(size * 0.2)
            Image(systemName: symbol)
                .resizable()
                .scaledToFit()
                .fontWeight(.semibold)
                .frame(width: size * 0.34, height: size * 0.34)
                .foregroundStyle(color.ink)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.25), radius: size * 0.05, y: size * 0.03)
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: Space.s4) {
        TrophyPlate("trophy", color: .blue, size: 64)
        TrophyPlate("figure.run", color: .green, size: 64)
        TrophyPlate("crown", color: .white, size: 140)
    }
    .padding()
    .background(Palette.surface1)
}
