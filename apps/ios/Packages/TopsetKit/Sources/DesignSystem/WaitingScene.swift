import SwiftUI

/// A `WaitingCard`'s picture, filling the card: the land at this hour with what the card is about on the trailing
/// side. It stands at the foot, so a card that grows with its words only gains sky. It says nothing to VoiceOver:
/// the words do.
struct WaitingScene: View {
    let picture: WaitingPicture
    let light: TrailLight

    /// How tall a card is at the default text size.
    static let height: CGFloat = 188
    /// The part at the foot the picture fills, which the title ends above.
    static let foot: CGFloat = 147
    /// The width on the trailing side that lines under the title stay out of.
    static let aside: CGFloat = 116

    /// The middle of the picture, from 0 to 1 across it.
    private static let across: CGFloat = 0.8
    /// The most a lifter grows to.
    private static let tallest: CGFloat = 126
    /// How tall the ground is.
    private static let ground: CGFloat = 26
    /// The plate that stands on it, and how far its lowest point is over the card's edge.
    private static let radius: CGFloat = 58
    private static let rest: CGFloat = 13

    var body: some View {
        GeometryReader { proxy in
            switch picture {
            case .lift(let id):
                LiftScene(id, light: light, across: Self.across, share: 0.67, tallest: Self.tallest)
            case .face(let face):
                onPlate(proxy.size) { person(face) }
            case .clock(let minutes):
                onPlate(proxy.size) { PlateClock(minutes: minutes) }
            case .days(let from, let to):
                onPlate(proxy.size) {}
                    .overlay(alignment: .bottomTrailing) {
                        DayMove(from: from, to: to).padding(.trailing, Space.s4).padding(.bottom, Space.s3)
                    }
            case .winners(let mark, let winners, let face):
                Landscape(light: light, stage: stage(proxy.size, radius: Self.tallest / 2))
                    .overlay(alignment: .bottom) {
                        WinnersCup(mark, winners: winners, height: 105, face: face)
                            .padding(.bottom, Space.s2)
                            .offset(x: proxy.size.width * (Self.across - 0.5))
                    }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private func person(_ face: (CGFloat) -> AnyView) -> some View {
        face(Self.radius * 1.24).padding(3).background(.white, in: .circle)
    }

    private func stage(_ size: CGSize, radius: CGFloat) -> Landscape.Stage {
        Landscape.Stage(foot: Self.ground, behind: middle(size), radius: radius)
    }

    /// The plate's middle.
    private func middle(_ size: CGSize) -> CGPoint {
        CGPoint(x: size.width * Self.across, y: size.height - Self.rest - Self.radius)
    }

    /// The plate standing on the ground, in front of the hills, with something at its centre.
    private func onPlate(_ size: CGSize, @ViewBuilder _ content: () -> some View) -> some View {
        let middle = middle(size)
        return ZStack {
            Landscape(light: light, stage: stage(size, radius: Self.radius))
            Canvas { context, _ in
                let foot = CGRect(
                    x: middle.x - Self.radius * 0.7, y: middle.y + Self.radius - 3, width: Self.radius * 1.4, height: 7)
                context.fill(Path(ellipseIn: foot), with: .color(light.shadow.opacity(0.5)))
                SunPlate(frame: CGRect(center: middle, radius: Self.radius), inks: light.plate, line: light.line)
                    .paint(in: context)
            }
            content().frame(width: Self.radius * 2, height: Self.radius * 2).position(middle)
        }
    }
}

/// Hands and hour marks on the plate behind them.
private struct PlateClock: View {
    let minutes: Int

    var body: some View {
        Canvas { context, size in
            let ink = GraphicsContext.Shading.color(TrailLight.day.ink)
            let radius = size.width / 2
            // The plate's own hub is covered, so the hands turn on a clean face.
            context.fill(
                Path(ellipseIn: CGRect(center: CGPoint(x: radius, y: radius), radius: radius * 0.76)),
                with: .color(TrailLight.day.plate.face))
            for hour in 0..<12 {
                context.stroke(
                    Self.hand(at: Double(hour) / 12, from: 0.62, to: 0.7, radius: radius), with: ink,
                    style: .init(lineWidth: hour.isMultiple(of: 3) ? 2.6 : 1.4, lineCap: .round))
            }
            context.stroke(
                Self.hand(at: Double(minutes % 720) / 720, to: 0.36, radius: radius), with: ink,
                style: .init(lineWidth: 5, lineCap: .round))
            context.stroke(
                Self.hand(at: Double(minutes % 60) / 60, to: 0.54, radius: radius), with: ink,
                style: .init(lineWidth: 3.4, lineCap: .round))
            context.fill(
                Path(ellipseIn: CGRect(center: CGPoint(x: radius, y: radius), radius: 4.5)), with: ink)
        }
    }

    /// A line out from the middle, `turn` of the way round, between two shares of the radius.
    private static func hand(at turn: Double, from: CGFloat = 0, to: CGFloat, radius: CGFloat) -> Path {
        let angle = turn * 2 * .pi
        let along = { (share: CGFloat) in
            CGPoint(x: radius * (1 + share * sin(angle)), y: radius * (1 - share * cos(angle)))
        }
        return Path { path in
            path.move(to: along(from))
            path.addLine(to: along(to))
        }
    }
}

#Preview {
    ScrollView { ComponentGallery.waitingCards.padding() }
        .background(Palette.bg)
}
