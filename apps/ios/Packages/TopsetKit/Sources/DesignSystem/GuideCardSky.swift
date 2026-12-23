import SwiftUI

/// The night sky behind the guide's card, with low hills under its buttons,
/// so the card is part of the same land as the pictures and still stands
/// apart from the screen it talks about. The words sit on clear sky.
struct GuideCardSky: View {
    /// How high the hills reach, from the bottom.
    let hills: CGFloat

    private static let light: TrailLight = .night
    /// Along the top and the trailing edge, clear of the words.
    private static let stars: [(across: CGFloat, down: CGFloat)] = [
        (0.34, 20), (0.47, 34), (0.58, 14), (0.7, 28), (0.94, 58),
    ]

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Self.light.sky[1]))
            for star in Self.stars {
                let dot = CGRect(x: size.width * star.across, y: star.down, width: 2, height: 2)
                context.fill(Path(ellipseIn: dot), with: .color(.white.opacity(0.6)))
            }
            // The plate is off to the right: it only lights the mountains.
            let away = CGRect(x: size.width * 1.2, y: 0, width: 0, height: 0)
            let land = LandPainter(size: size, light: Self.light, sun: away)
            let top = 1 - hills / max(size.height, 1)
            let lower = 1 - hills * 0.66 / max(size.height, 1)
            let far = [Peak(0.12, top, 0.5, 0.5), Peak(0.62, top + 0.04, 0.5, 0.5), Peak(1, top - 0.03, 0.5, 0.5)]
            let near = [Peak(0.34, lower, 0.6, 0.6), Peak(0.84, lower, 0.6, 0.6)]
            land.mountains(.init(peaks: far, inks: Self.light.near, foot: size.height + 4), in: context)
            land.mountains(
                near, inks: LitInks(lit: Self.light.near.shade, shade: Self.light.ground), foot: size.height + 4,
                seed: 40,
                in: context)
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        GuideCardSky(hills: 84).frame(height: 230).clipShape(.rect(cornerRadius: Radius.dock))
        GuideCardSky(hills: 34).frame(height: 130).clipShape(.rect(cornerRadius: Radius.dock))
    }
    .padding()
    .background(Palette.bg)
}
