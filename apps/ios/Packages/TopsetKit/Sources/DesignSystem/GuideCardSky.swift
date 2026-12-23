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
            context.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .linearGradient(
                    Gradient(colors: Self.light.sky), startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height * 1.5)))
            for star in Self.stars {
                let dot = CGRect(x: size.width * star.across, y: star.down, width: 2, height: 2)
                context.fill(Path(ellipseIn: dot), with: .color(.white.opacity(0.6)))
            }
            for ridge in 0..<2 {
                context.fill(Self.ridge(ridge, size: size, hills: hills), with: .color(Self.light.hills[ridge]))
            }
        }
        .accessibilityHidden(true)
    }

    /// One line of hills: 0 is the far one.
    static func ridge(_ index: Int, size: CGSize, hills: CGFloat) -> Path {
        let far = index == 0
        let top = size.height - hills * (far ? 1 : 0.62)
        let layout = LiftSceneLayout(size: size, across: 0.5)
        return layout.below { x in
            let turn = x / max(size.width, 1)
            return top + hills * 0.16 * sin(turn * (far ? 6.9 : 10.4) + (far ? 0.6 : 3))
        }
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
