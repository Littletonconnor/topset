import SwiftUI

/// A small uppercase tag: "Week 4 of 8" on the control fill, "PR" on blue,
/// or a record set in History, "PR" on gold.
public struct Badge: View {
    public enum Tone: Sendable {
        case plain
        case prominent
        /// A record: gold, as everywhere a record shows.
        case record
    }

    private let text: String
    private let tone: Tone

    public init(verbatim text: String, prominent: Bool = false) {
        self.text = text
        tone = prominent ? .prominent : .plain
    }

    public init(verbatim text: String, tone: Tone) {
        self.text = text
        self.tone = tone
    }

    public var body: some View {
        Text(verbatim: text)
            .font(.topsetLabel)
            .textCase(.uppercase)
            .tracking(0.4)
            .foregroundStyle(ink)
            .padding(.horizontal, 7)
            .frame(minHeight: 20)
            .background(fill, in: .rect(cornerRadius: 6))
    }

    private var ink: Color {
        switch tone {
        case .plain: Palette.ink2
        case .prominent: Palette.onAccent
        case .record: Palette.onRecord
        }
    }

    private var fill: Color {
        switch tone {
        case .plain: Palette.fillControl
        case .prominent: Palette.accent
        case .record: Palette.recordFillTop
        }
    }
}

#Preview {
    HStack {
        Badge(verbatim: "Week 4 of 8")
        Badge(verbatim: "PR", prominent: true)
        Badge(verbatim: "PR", tone: .record)
    }
    .padding()
    .background(Palette.surface1)
}
