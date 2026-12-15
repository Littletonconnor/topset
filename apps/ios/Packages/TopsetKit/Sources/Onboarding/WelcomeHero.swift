import DesignSystem
import SwiftUI

/// The welcome picture: three logged sets stacked into the Stack icon,
/// narrowest on top and that one blue. It is an example, not the person's
/// data, and reads as one sentence to VoiceOver.
struct WelcomeHero: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 10) {
            pill("Squat", "315 × 5", size: CGSize(width: 196, height: 64), top: true)
            pill("Bench", "225 × 6", size: CGSize(width: 268, height: 60), top: false)
            pill("Deadlift", "405 × 3", size: CGSize(width: 340, height: 60), top: false)
        }
        .frame(maxWidth: .infinity)
        // The pills are drawn at fixed sizes, like the app icon they echo, so
        // their text stays at the default size; VoiceOver reads the label below.
        .dynamicTypeSize(.large)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("An example log: squat 315 by 5, bench 225 by 6, deadlift 405 by 3.")
    }

    private func pill(_ lift: LocalizedStringKey, _ figures: String, size: CGSize, top: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s2) {
            Text(lift)
                .font(.topsetFootnote)
                .fontWeight(.medium)
                .foregroundStyle(top ? Palette.onAccent.opacity(0.75) : Palette.ink2)
            Text(verbatim: figures)
                .font(top ? .topsetTitle3 : .topsetHeadline)
                .fontWeight(.bold)
                .monospacedDigit()
                .foregroundStyle(top ? Palette.onAccent : Palette.ink)
        }
        .frame(maxWidth: size.width, minHeight: size.height)
        .background(
            top ? Palette.accent : (colorScheme == .dark ? Palette.surface1 : Color.white),
            in: .capsule
        )
        .shadow(
            color: top ? Palette.accent.opacity(0.45) : .black.opacity(colorScheme == .dark ? 0 : 0.05),
            radius: top ? 18 : 10, y: top ? 6 : 3)
    }
}

#Preview {
    WelcomeHero()
        .padding()
        .background(Palette.bg)
}
