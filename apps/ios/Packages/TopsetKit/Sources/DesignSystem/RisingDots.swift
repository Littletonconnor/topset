import SwiftUI

/// A lift's numbers as dots in the sky of a `PictureCard`, oldest first, up to
/// the lifter: a faint line steps from one to the next, and the latest is
/// blue. They stay in a band at the foot of the card, under its words. It
/// says nothing to VoiceOver: the words above it do.
public struct RisingDots: View {
    private let values: [Double]
    private let ink: Color
    private let room: Room

    /// What the dots stay clear of.
    struct Room {
        var leading: CGFloat = 26
        var trailing: CGFloat = 26
        /// Under the lowest dot, for the land.
        var below: CGFloat = 35
    }

    /// How much of a landscape's foot the dots take: the words end above it.
    public static let foot: CGFloat = 84
    /// How tall they are on their own, on a plain card.
    public static let height: CGFloat = 60

    /// From the lowest dot to the highest.
    private static let rise: CGFloat = 39

    /// - Parameters:
    ///   - ink: the colour of words over the same landscape.
    ///   - leading: the room before the first dot.
    ///   - trailing: the room after the last one, where the lifter stands.
    ///   - below: the room under the lowest dot, for the land.
    public init(_ values: [Double], ink: Color, leading: CGFloat = 26, trailing: CGFloat = 26, below: CGFloat = 35) {
        self.values = values
        self.ink = ink
        room = Room(leading: leading, trailing: trailing, below: below)
    }

    public var body: some View {
        Arriving { progress in
            Canvas { context, size in
                let dots = Self.dots(values, in: size, room: room)
                guard let last = dots.last else { return }
                context.stroke(
                    Self.steps(dots).trimmedPath(from: 0, to: min(1, max(0, progress))),
                    with: .color(ink.opacity(0.28)),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                let radius = Self.radius(dots)
                // Each dot grows as the line gets to it, today's last.
                for (place, dot) in dots.dropLast().enumerated() {
                    context.fill(
                        Self.circle(dot, radius * Turns.share(place, of: dots.count, at: progress)), with: .color(ink))
                }
                let grown = Turns.share(dots.count - 1, of: dots.count, at: progress)
                context.fill(Self.circle(last, Self.marker * grown), with: .color(.white))
                context.fill(Self.circle(last, max(0, Self.marker * grown - 2.5)), with: .color(Palette.plateBlue))
            }
        }
        .accessibilityHidden(true)
    }

    /// The latest dot's radius, its white ring included.
    private static let marker: CGFloat = 9.6

    /// Each value's place: evenly across, the highest value at the top of the band.
    static func dots(_ values: [Double], in size: CGSize, room: Room) -> [CGPoint] {
        guard let low = values.min(), let high = values.max() else { return [] }
        let bottom = size.height - room.below
        let step = max(size.width - room.leading - room.trailing, 0) / CGFloat(max(values.count - 1, 1))
        return values.enumerated().map { place, value in
            let share = high > low ? CGFloat((value - low) / (high - low)) : 0.5
            return CGPoint(x: room.leading + step * CGFloat(place), y: bottom - rise * share)
        }
    }

    /// Smaller the closer the dots stand, so three months of workouts don't run together.
    static func radius(_ dots: [CGPoint]) -> CGFloat {
        guard dots.count > 1 else { return 4.6 }
        return min(4.6, max(1.8, (dots[1].x - dots[0].x) * 0.42))
    }

    /// Level until the next dot, then up or down to it.
    private static func steps(_ dots: [CGPoint]) -> Path {
        Path { path in
            for (place, dot) in dots.enumerated() {
                if place == 0 {
                    path.move(to: dot)
                } else {
                    path.addLine(to: CGPoint(x: dot.x, y: dots[place - 1].y))
                    path.addLine(to: dot)
                }
            }
        }
    }

    private static func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }
}

#Preview {
    PictureCard(height: 176, foot: RisingDots.foot, aside: 158, ink: TrailLight.day.ink) {
        PictureWords("Back Squat", [.init("Up 11")], detail: "Est. max 283 · 12 weeks")
    } picture: {
        LiftScene("back-squat", light: .day, across: 0.8, tallest: 152)
            .overlay { RisingDots([272, 270, 274, 275, 278, 278, 283], ink: TrailLight.day.ink, trailing: 154) }
    }
    .padding()
    .background(Palette.bg)
}
