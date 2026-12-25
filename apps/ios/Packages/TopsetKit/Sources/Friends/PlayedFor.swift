import DesignSystem
import SwiftUI

/// "Playing for coffee", under a challenge that is for something.
struct PlayedFor: View {
    private let prize: String

    init(_ prize: String) { self.prize = prize }

    var body: some View {
        Label {
            Text("Playing for \(prize)")
        } icon: {
            Image(systemName: "gift").accessibilityHidden(true)
        }
        .font(.topsetFootnote)
        .foregroundStyle(Palette.ink2)
    }
}

/// What a new challenge is for, in a few words, or nothing.
struct PlayingForRow: View {
    @Binding var prize: String

    /// As the server takes it.
    static let longest = 30

    var body: some View {
        SideBySide {
            Text("Playing for").font(.topsetBody).foregroundStyle(Palette.ink).accessibilityHidden(true)
        } trailing: {
            TextField("Coffee", text: $prize)
                .font(.topsetBody)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.trailing)
                .submitLabel(.done)
                .accessibilityLabel(Text("Playing for"))
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: 52)
        .cardSurface()
        .onChange(of: prize) { _, now in
            if now.count > Self.longest { prize = String(now.prefix(Self.longest)) }
        }
    }

    /// What is sent: nil when it is left empty.
    static func sent(_ prize: String) -> String? {
        let words = prize.trimmingCharacters(in: .whitespacesAndNewlines)
        return words.isEmpty ? nil : words
    }
}
