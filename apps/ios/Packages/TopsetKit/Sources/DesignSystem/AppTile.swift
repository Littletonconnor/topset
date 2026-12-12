import SwiftUI

/// An AI app's tile on Connect your AI and AI connections: its letters on
/// its brand colour. Letters, not logos, so no app's trademark is redrawn;
/// the colour is what makes each one recognisable at a glance.
public struct AppTile: View {
    /// The apps Topset names, by the same keys as `AIClient`.
    public enum App: String, CaseIterable, Sendable {
        case claude
        case chatgpt
        case gemini
        case cursor
        case other

        /// "C", "GPT", "G", "GB" (Grok Build, once Cursor), "•".
        public var letters: String {
            switch self {
            case .claude: "C"
            case .chatgpt: "GPT"
            case .gemini: "G"
            case .cursor: "GB"
            case .other: "•"
            }
        }
    }

    private let app: App
    private let size: CGFloat

    /// A tile for an app key; an unknown key gets the neutral tile.
    public init(_ key: String, size: CGFloat = 40) {
        self.app = App(rawValue: key) ?? .other
        self.size = size
    }

    public var body: some View {
        Text(verbatim: app.letters)
            .font(
                .system(
                    size: size * (app.letters.count > 2 ? 0.3 : app.letters.count == 2 ? 0.35 : 0.43),
                    weight: .heavy)
            )
            .tracking(app.letters.count > 2 ? -0.2 : 0)
            .foregroundStyle(ink)
            .frame(width: size, height: size)
            .background(fill, in: shape)
            .overlay { shape.strokeBorder(outline, lineWidth: 0.5) }
            .accessibilityHidden(true)
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: size * 0.275, style: .continuous) }

    private var fill: AnyShapeStyle {
        switch app {
        case .claude: AnyShapeStyle(Palette.aiClaude)
        case .chatgpt: AnyShapeStyle(Palette.aiChatGPT)
        case .gemini:
            AnyShapeStyle(
                LinearGradient(
                    stops: [
                        .init(color: Palette.aiGeminiStart, location: 0),
                        .init(color: Palette.aiGeminiMid, location: 0.62),
                        .init(color: Palette.aiGeminiEnd, location: 1),
                    ], startPoint: .topLeading, endPoint: .bottomTrailing))
        case .cursor: AnyShapeStyle(Palette.aiGrok)
        case .other: AnyShapeStyle(Palette.surface3)
        }
    }

    private var ink: Color {
        switch app {
        case .cursor: Palette.aiInkBlack
        case .other: Palette.ink
        default: Palette.aiInkWhite
        }
    }

    /// A hairline where the tile would vanish: ChatGPT's black on dark,
    /// Grok Build's white on light. `separator` is light on dark and dark on
    /// light, so one token covers both.
    private var outline: Color {
        switch app {
        case .chatgpt, .cursor: Palette.separator
        default: .clear
        }
    }
}

#Preview {
    HStack {
        ForEach(AppTile.App.allCases, id: \.self) { AppTile($0.rawValue) }
    }
    .padding()
    .background(Palette.bg)
}
