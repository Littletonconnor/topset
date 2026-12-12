import SwiftUI

/// A small uppercase tag: "Week 4 of 8" on the control fill, or "PR" on volt.
public struct Badge: View {
    private let text: String
    private let prominent: Bool

    public init(verbatim text: String, prominent: Bool = false) {
        self.text = text
        self.prominent = prominent
    }

    public var body: some View {
        Text(verbatim: text)
            .font(.topsetLabel)
            .textCase(.uppercase)
            .tracking(0.4)
            .foregroundStyle(prominent ? Palette.onAccent : Palette.ink2)
            .padding(.horizontal, 7)
            .frame(minHeight: 20)
            .background(prominent ? Palette.accent : Palette.fillControl, in: .rect(cornerRadius: 6))
    }
}

#Preview {
    HStack {
        Badge(verbatim: "Week 4 of 8")
        Badge(verbatim: "PR", prominent: true)
    }
    .padding()
    .background(Palette.surface1)
}
