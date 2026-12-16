import SwiftUI

/// A one-line status in place, above what it's about: offline, a sign-in
/// problem, what a copied program started from. The tone shows in the symbol
/// only, never in a coloured card. A title, one line that says what happens
/// next, and at most one pill to fix it (Resend, Turn on).
public struct Notice<Action: View>: View {
    public enum Tone: Sendable {
        /// Something to know: blue symbol.
        case info
        /// Something to watch: orange symbol.
        case attention
        /// Something stopped: red symbol.
        case problem
    }

    private let tone: Tone
    private let systemImage: String?
    private let title: Text
    private let detail: Text?
    private let action: Action

    public init(
        _ tone: Tone, systemImage: String? = nil, title: Text, detail: Text? = nil,
        @ViewBuilder action: () -> Action
    ) {
        self.tone = tone
        self.systemImage = systemImage
        self.title = title
        self.detail = detail
        self.action = action()
    }

    public var body: some View {
        HStack(alignment: .center, spacing: Space.s3) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
                Image(systemName: systemImage ?? defaultSymbol)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(color)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    title.font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                    detail?.font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            action
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }

    private var defaultSymbol: String {
        switch tone {
        case .info: "info.circle"
        case .attention: "exclamationmark.circle.fill"
        case .problem: "exclamationmark.triangle.fill"
        }
    }

    private var color: Color {
        switch tone {
        case .info: Palette.accentText
        case .attention: Palette.attention
        case .problem: Palette.alert
        }
    }
}

extension Notice where Action == EmptyView {
    public init(_ tone: Tone, systemImage: String? = nil, title: Text, detail: Text? = nil) {
        self.init(tone, systemImage: systemImage, title: title, detail: detail) { EmptyView() }
    }
}

#Preview {
    VStack(spacing: Space.s3) {
        Notice(
            .attention, systemImage: "wifi.slash", title: Text(verbatim: "Offline"),
            detail: Text(verbatim: "Your sets save on this iPhone and sync when you’re back."))
        Notice(.problem, title: Text(verbatim: "That code has expired"), detail: Text(verbatim: "Send a new one.")) {
            Button("Resend") {}.buttonStyle(.pill)
        }
    }
    .padding()
    .background(Palette.bg)
}
