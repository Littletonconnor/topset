import SwiftUI

/// The one way a new best shows, everywhere: the gold star, with "New best"
/// beside it where there is room. One symbol for one meaning, as Fitness
/// keeps its award marks, so the lifter learns it once. A marker, so it
/// never taps and never sits on a tile. A shared picture says "PR" instead,
/// the word people outside the app know.
public struct NewBestMark: View {
    public enum Style: Equatable, Sendable {
        /// The star and "New best".
        case words
        /// The star alone, for a row with no room; VoiceOver still says "New best".
        case star
        /// The star and the day's news on gold, over a picture or a card: "New best today", "Goal reached".
        case pill(String)
    }

    private let style: Style

    public init(_ style: Style = .words) {
        self.style = style
    }

    public var body: some View {
        if case .pill(let news) = style {
            HStack(spacing: Space.s1) {
                Image(systemName: "star.fill").font(.topsetMicro).accessibilityHidden(true)
                Text(verbatim: news).font(.topsetFootnote.weight(.semibold))
            }
            .foregroundStyle(Palette.onRecord)
            .padding(.horizontal, Space.s2)
            .padding(.vertical, 2)
            .background(Palette.recordFill, in: .capsule)
        } else {
            star
        }
    }

    private var star: some View {
        HStack(spacing: Space.s1) {
            Image(systemName: "star.fill")
                .font(.topsetMicro)
                .frame(minWidth: 14, minHeight: 14)
            if style == .words {
                Text("New best").font(.topsetLabel)
            }
        }
        .foregroundStyle(Palette.record)
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("New best"))
    }
}

#Preview {
    VStack(spacing: Space.s3) {
        NewBestMark()
        NewBestMark(.star)
        NewBestMark(.pill("New best today"))
    }
    .padding()
    .background(Palette.surface1)
}
