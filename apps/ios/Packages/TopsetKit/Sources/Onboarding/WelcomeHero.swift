import DesignSystem
import SwiftUI

/// The welcome picture: three logged sets stacked like the Stack icon, widest
/// at the bottom, with today's top set in volt and a note from your AI above.
/// It is an example, not the person's data, and reads as one sentence to
/// VoiceOver.
struct WelcomeHero: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 9) {
            aiNote.padding(.bottom, Space.s1)
            topSet.padding(.horizontal, 56)
            set("Bench Press", "225 × 6 @ 8.5").padding(.horizontal, 30)
            set("Deadlift", "405 × 3 @ 8").padding(.horizontal, Space.s1)
        }
        .padding(.horizontal, Space.s4)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .background { backdrop }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            "An example log: a back squat top set of 315 by 5 at RPE 8, and your AI suggesting 5 pounds more next week."
        )
    }

    private var aiNote: some View {
        HStack(spacing: Space.s2) {
            Image(systemName: "sparkle").foregroundStyle(Palette.accentText)
            Text("Your AI:").fontWeight(.semibold).foregroundStyle(Palette.ink)
            Text("squat is moving, +5 lb next week").foregroundStyle(Palette.ink2)
        }
        .font(.topsetFootnote)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, Space.s3)
        .frame(minHeight: 36)
        .background(colorScheme == .dark ? Palette.surface2 : Palette.surface1, in: .capsule)
        .shadow(color: .black.opacity(colorScheme == .dark ? 0 : 0.06), radius: 12, y: 4)
    }

    private var topSet: some View {
        HStack {
            VStack(alignment: .leading, spacing: 0) {
                Text("Back Squat").font(.topsetFootnote).fontWeight(.bold).opacity(0.62)
                Text(verbatim: "315 × 5 @ 8").numberStyle(.sm).fontWeight(.heavy)
            }
            Spacer(minLength: Space.s2)
            VStack(alignment: .trailing, spacing: 0) {
                Text("Top set").font(.topsetLabel).textCase(.uppercase)
                Text(verbatim: "e1RM 367").font(.topsetFootnote).monospacedDigit().opacity(0.62)
            }
        }
        .foregroundStyle(Palette.onAccent)
        .padding(.horizontal, 18)
        .frame(minHeight: 66)
        .background(Palette.accent, in: .rect(cornerRadius: 22, style: .continuous))
        .shadow(color: Palette.accent.opacity(colorScheme == .dark ? 0.28 : 0.45), radius: 15, y: 10)
    }

    private func set(_ exercise: LocalizedStringKey, _ figures: String) -> some View {
        HStack {
            Text(exercise).font(.topsetFootnote).fontWeight(.semibold).foregroundStyle(Palette.ink2)
            Spacer(minLength: Space.s2)
            Text(verbatim: figures).font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
        }
        .padding(.horizontal, 18)
        .frame(minHeight: 58)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.lg, style: .continuous))
        .shadow(color: .black.opacity(colorScheme == .dark ? 0 : 0.06), radius: 12, y: 4)
    }

    /// A faint training-log grid and a volt glow behind the top set.
    private var backdrop: some View {
        let line = Palette.ink.opacity(0.05)
        return ZStack {
            Canvas { context, size in
                var grid = Path()
                let step: CGFloat = 26
                for x in stride(
                    from: size.width.truncatingRemainder(dividingBy: step) / 2, through: size.width, by: step)
                {
                    grid.move(to: CGPoint(x: x, y: 0))
                    grid.addLine(to: CGPoint(x: x, y: size.height))
                }
                for y in stride(from: 0, through: size.height, by: step) {
                    grid.move(to: CGPoint(x: 0, y: y))
                    grid.addLine(to: CGPoint(x: size.width, y: y))
                }
                context.stroke(grid, with: .color(line), lineWidth: 1)
            }
            .mask(RadialGradient(colors: [.black, .clear], center: .center, startRadius: 40, endRadius: 260))
            RadialGradient(
                colors: [Palette.accent.opacity(colorScheme == .dark ? 0.16 : 0.30), .clear],
                center: UnitPoint(x: 0.5, y: 0.55),
                startRadius: 0,
                endRadius: 220
            )
        }
        .ignoresSafeArea(edges: .top)
        .accessibilityHidden(true)
    }
}

#Preview {
    WelcomeHero()
        .frame(height: 420)
        .background(Palette.bg)
}
