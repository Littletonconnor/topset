import SwiftUI

/// A card from the front, with its number in two corners and its move or its
/// suit in the middle. With its move it has a small suit for every rep, half
/// down each side, as a real card counts itself.
struct PlayingCardFace: View {
    let card: PlayingCard
    let width: CGFloat
    /// The light on the move drawn on it; nil shows the suit instead.
    let light: TrailLight?

    var body: some View {
        let size = CGSize(width: width, height: width * CardDeckShape.tall)
        ZStack {
            RoundedRectangle(cornerRadius: width * 0.09)
                .fill(
                    LinearGradient(
                        colors: [.white, .white, TrailLight.color(0xEEF1F3)], startPoint: .topLeading,
                        endPoint: .bottomTrailing)
                )
                .shadow(color: .black.opacity(0.28), radius: width * 0.06, y: width * 0.03)
            RoundedRectangle(cornerRadius: width * 0.065)
                .strokeBorder(ink.opacity(0.16), lineWidth: max(0.6, width * 0.004))
                .padding(width * 0.03)
            if let light {
                LitLifter(
                    drawing: ExerciseIconMap.drawing(for: card.exerciseID), light: light,
                    layout: LiftSceneLayout(
                        size: size, across: 0.5, share: 1, clear: size.height * 0.24, tallest: width * 0.62))
            } else {
                Image(systemName: card.suit.symbol).font(.system(size: width * 0.44)).foregroundStyle(ink)
            }
        }
        .overlay(alignment: .topLeading) { corner(reps: card.reps - card.reps / 2) }
        .overlay(alignment: .bottomTrailing) { corner(reps: card.reps / 2).rotationEffect(.degrees(180)) }
        .frame(width: size.width, height: size.height)
    }

    private func corner(reps: Int) -> some View {
        VStack(spacing: 0) {
            Text(verbatim: card.mark).font(.system(size: width * 0.2, weight: .bold))
            Image(systemName: card.suit.symbol).font(.system(size: width * 0.12))
            if light != nil {
                VStack(spacing: width * 0.022) {
                    ForEach(0..<reps, id: \.self) { _ in
                        Image(systemName: card.suit.symbol).font(.system(size: width * 0.058))
                    }
                }
                .padding(.top, width * 0.05)
            }
        }
        .foregroundStyle(ink)
        .padding(width * 0.05)
    }

    private var ink: Color { TrailLight.color(card.suit.isRed ? 0xD7322B : 0x14242C) }
}
