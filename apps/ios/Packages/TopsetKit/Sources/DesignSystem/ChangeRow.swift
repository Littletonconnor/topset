import SwiftUI

/// One line of a change: what it was, struck through, and what it becomes.
/// Review screens use it for an AI's draft and for the lifter's own edits.
public struct ChangeRow: View {
    public enum Style: Sendable {
        case added
        case removed
        case changed
    }

    private let style: Style
    private let from: String?
    private let to: String?

    public init(_ style: Style, from: String?, to: String?) {
        self.style = style
        self.from = from
        self.to = to
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s3) {
            Image(systemName: symbol)
                .font(.topsetFootnote.weight(.bold))
                .foregroundStyle(style == .removed ? Palette.ink3 : Palette.accentText)
                .frame(width: 20).inFixedShape()
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                if let from {
                    Text(verbatim: from)
                        .font(.topsetFootnote)
                        .strikethrough(style != .added)
                        .foregroundStyle(Palette.ink2)
                        .accessibilityLabel(Text("Was \(from)"))
                }
                if let to {
                    Text(verbatim: to)
                        .font(.topsetCallout)
                        .foregroundStyle(Palette.ink)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .combine)
    }

    private var symbol: String {
        switch style {
        case .added: "plus"
        case .removed: "minus"
        case .changed: "arrow.right"
        }
    }
}

#Preview {
    VStack(alignment: .leading) {
        ChangeRow(
            .changed, from: "Incline DB Press · 3 × 8–10 · 65", to: "Low-Incline Bench Press · 3 × 6–8 · 155")
        ChangeRow(.added, from: nil, to: "Lateral Raise · 3 × 12–15")
        ChangeRow(.removed, from: "Cable Fly · 3 × 12–15", to: nil)
    }
    .padding()
    .background(Palette.bg)
}
