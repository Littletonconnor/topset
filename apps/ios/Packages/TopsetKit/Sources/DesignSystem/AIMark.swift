import SwiftUI

/// An AI app's tile: its initials on a colour close to its own, never its
/// logo (the brands' rules need approval before their marks appear). Claude
/// is C on coral, ChatGPT GPT on black, Gemini G on its blue-to-rose
/// gradient, Grok GK on white; any other app a dot on grey. The tile
/// is the same in both themes, with a hairline where it would sink into the
/// background.
public struct AIMark: View {
    /// Raw values match the stored client names, so `Brand(rawValue:)` takes
    /// a connection's client directly. Grok is stored as `cursor`.
    public enum Brand: String, CaseIterable, Sendable {
        case claude
        case chatgpt
        case gemini
        case grok = "cursor"
        case other

        /// xAI's apps sign their work as Grok or Grok Build, not `cursor`.
        init(client: String) {
            self = ["grok", "grok build"].contains(client) ? .grok : Self(rawValue: client) ?? .other
        }

        var letters: String {
            switch self {
            case .claude: "C"
            case .chatgpt: "GPT"
            case .gemini: "G"
            case .grok: "GK"
            case .other: "•"
            }
        }

        /// Letter size as a share of the tile: longer initials run smaller.
        var scale: CGFloat {
            switch letters.count {
            case 3: 0.3
            case 2: 0.35
            default: 0.425
            }
        }

        var ink: Color {
            self == .grok ? .black : .white
        }

        var tile: AnyShapeStyle {
            switch self {
            case .claude: AnyShapeStyle(Self.color(0xD97757))
            case .chatgpt: AnyShapeStyle(Color.black)
            case .gemini:
                AnyShapeStyle(
                    LinearGradient(
                        stops: [
                            .init(color: Self.color(0x4285F4), location: 0),
                            .init(color: Self.color(0x9B72CB), location: 0.62),
                            .init(color: Self.color(0xD96570), location: 1),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
            case .grok: AnyShapeStyle(Color.white)
            case .other: AnyShapeStyle(Self.color(0x2C2C2E))
            }
        }

        /// A black tile gets a light hairline and a white one a dark hairline,
        /// so each still shows on the theme it matches.
        var edge: Color {
            switch self {
            case .chatgpt: .white.opacity(0.24)
            case .grok: .black.opacity(0.2)
            case .claude, .gemini, .other: .clear
            }
        }

        private static func color(_ hex: Int) -> Color {
            Color(uiColor: UIColor(hex: hex, alpha: 1))
        }
    }

    private let brand: Brand
    private let base: CGFloat
    /// Grows the tile with the text beside it, up to 1.6×, so larger text
    /// sizes get larger initials too.
    @ScaledMetric(relativeTo: .body) private var textScale: CGFloat = 1
    private var size: CGFloat { base * min(textScale, 1.6) }

    /// `client` is the stored client name ("claude", "chatgpt", "gemini",
    /// "cursor") or an author's name in lower case; anything else gets the
    /// grey dot tile.
    public init(client: String, size: CGFloat = 40) {
        brand = Brand(client: client)
        base = size
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.275, style: .continuous)
        Text(verbatim: brand.letters)
            .font(.system(size: size * brand.scale, weight: .heavy))
            .foregroundStyle(brand.ink)
            .frame(width: size, height: size)
            .background(brand.tile, in: shape)
            .overlay(shape.strokeBorder(brand.edge, lineWidth: 0.5))
            .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: Space.s3) {
        ForEach(AIMark.Brand.allCases, id: \.self) { brand in
            HStack(spacing: Space.s3) {
                AIMark(client: brand.rawValue)
                AIMark(client: brand.rawValue, size: 64)
            }
        }
    }
    .padding()
    .background(Palette.bg)
}
