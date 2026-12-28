import SwiftUI

/// ▶ and a word, on a picture whose whole card taps: what a tap does. A
/// drawing of a button, never one of its own.
public struct StartPill: View {
    private let title: Text
    private let isStart: Bool

    /// - Parameter isStart: a workout starts, so it has the play mark. Any other action is words, a size smaller.
    public init(title: Text, isStart: Bool = true) {
        self.title = title
        self.isStart = isStart
    }

    public var body: some View {
        HStack(spacing: 6) {
            if isStart { Image(systemName: "play.fill").imageScale(.small) }
            title
        }
        .font(isStart ? .topsetHeadline : .system(.subheadline, weight: .semibold))
        .foregroundStyle(Palette.onAccent)
        .padding(.horizontal, isStart ? Space.s5 : 18)
        .frame(minHeight: isStart ? HitTarget.min : 36)
        .background(Palette.accent, in: .capsule)
    }
}

#Preview {
    StartPill(title: Text("Start")).padding().background(Palette.bg)
}
