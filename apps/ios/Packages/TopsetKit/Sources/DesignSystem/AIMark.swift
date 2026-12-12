import SwiftUI

/// An AI app's own logo on its own tile, as on that app's Home Screen icon:
/// Claude's spark on clay, the OpenAI knot on white, Gemini's colour spark on
/// white, Grok on black. An app Topset doesn't recognise gets a link glyph.
/// The tile is the same in both themes; light tiles get a hairline so they
/// still read on a light background.
public struct AIMark: View {
    /// Raw values match the stored client names, so `Brand(rawValue:)` takes
    /// a connection's client directly. Grok Build is stored as `cursor`.
    public enum Brand: String, CaseIterable, Sendable {
        case claude
        case chatgpt
        case gemini
        case grokBuild = "cursor"
        case other

        /// The asset in AIMarks.xcassets; nil draws the link glyph.
        var asset: String? {
            switch self {
            case .claude: "ai-claude"
            case .chatgpt: "ai-chatgpt"
            case .gemini: "ai-gemini"
            case .grokBuild: "ai-grok"
            case .other: nil
            }
        }

        var tile: Color {
            switch self {
            case .claude: Color(uiColor: UIColor(hex: 0xD97757, alpha: 1))
            case .chatgpt, .gemini: .white
            case .grokBuild: .black
            case .other: Color(uiColor: UIColor(hex: 0x2C2C2E, alpha: 1))
            }
        }

        /// The hairline around the tile, so white tiles show on light screens
        /// and black ones on dark.
        var edge: Color {
            switch self {
            case .chatgpt, .gemini: .black.opacity(0.12)
            case .grokBuild: .white.opacity(0.18)
            case .claude, .other: .clear
            }
        }
    }

    private let brand: Brand
    private let size: CGFloat

    /// `client` is the stored client name ("claude", "chatgpt", "gemini",
    /// "cursor"); anything else shows the link glyph.
    public init(client: String, size: CGFloat = 40) {
        brand = Brand(rawValue: client) ?? .other
        self.size = size
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.275, style: .continuous)
        mark
            .frame(width: size, height: size)
            .background(brand.tile, in: shape)
            .overlay(shape.strokeBorder(brand.edge, lineWidth: 0.5))
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var mark: some View {
        if let asset = brand.asset {
            Image(asset, bundle: .module)
                .renderingMode(.original)
                .resizable()
                .scaledToFit()
                .frame(width: size * 0.58, height: size * 0.58)
        } else {
            Image(systemName: "link")
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundStyle(.white)
        }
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
