import SwiftUI

/// ✕ in the top corner of a card on a shelf, over its picture. The words beside it keep clear of it by `room`.
struct HideCardButton: View {
    /// What the card says, so VoiceOver names the one it hides.
    let title: String
    let action: () -> Void

    /// What a card's first line leaves free on its trailing side.
    static let room = HitTarget.min - Space.s2

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 12, weight: .bold))
                .inFixedShape()
                .onSky(.day)
                .frame(width: 30, height: 30)
                .background(.white.opacity(0.62), in: .circle)
                .frame(width: HitTarget.min, height: HitTarget.min)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(Space.s1)
        .accessibilityLabel(Text("Hide \(title)"))
    }
}

#Preview {
    HideCardButton(title: "Set your goal") {}.padding().background(Palette.accent)
}
