import SwiftUI

/// ▶ and a word, on a picture whose whole card taps: what a tap does. A
/// drawing of a button, never one of its own.
struct StartPill: View {
    let title: Text

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "play.fill").imageScale(.small)
            title
        }
        .font(.topsetHeadline)
        .foregroundStyle(Palette.onAccent)
        .padding(.horizontal, Space.s5)
        .frame(minHeight: HitTarget.min)
        .background(Palette.accent, in: .capsule)
    }
}

#Preview {
    StartPill(title: Text("Start")).padding().background(Palette.bg)
}
