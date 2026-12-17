import SwiftUI

/// A small grey tag in sentence case: "Week 4 of 8", "Default", "Current".
/// Never blue, because blue is for what taps, and never gold: a new best is
/// `NewBestMark`, the one way a record shows.
public struct Badge: View {
    private let text: String

    public init(verbatim text: String) {
        self.text = text
    }

    public var body: some View {
        Text(verbatim: text)
            .font(.topsetLabel)
            .foregroundStyle(Palette.ink2)
            .padding(.horizontal, 7)
            .frame(minHeight: 20)
            .background(Palette.fillControl, in: .rect(cornerRadius: 6))
    }
}

#Preview {
    Badge(verbatim: "Week 4 of 8")
        .padding()
        .background(Palette.surface1)
}
