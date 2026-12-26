import SwiftUI

/// The plate in the sky as high as a few friends have kept it, with a dotted
/// arc where it will be by morning. It says nothing to VoiceOver: the words beside it do.
public struct KeptSun: View {
    private let height: Double
    private let byMorning: Double?
    private let isDown: Bool
    private let light: TrailLight
    private let place: PicturePlace

    /// - Parameters:
    ///   - height: from 0 at the hills to 1 at the top of the sky.
    ///   - byMorning: where it sinks to tonight; nil to leave it out.
    ///   - isDown: it has set.
    public init(
        height: Double, byMorning: Double? = nil, isDown: Bool = false, light: TrailLight,
        place: PicturePlace = .card
    ) {
        self.height = height
        self.byMorning = byMorning
        self.isDown = isDown
        self.light = light
        self.place = place
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = KeptSunShape(room: PictureRoom(proxy.size, place: place))
            let sinks = isDown ? nil : byMorning.flatMap { shape.sinks(from: height, to: $0) ? $0 : nil }
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    let sun = isDown ? shape.down : shape.sun(height)
                    FieldPainter(size: size, light: light, horizon: shape.horizon, sun: sun).paint(in: context)
                    if let sinks { arc(under: shape.sun(sinks), in: context) }
                    LandPainter(size: size, light: light, sun: .zero).grain(in: context)
                }
                if let sinks, let spot = shape.label(under: sinks) {
                    Text("By morning")
                        .font(.topsetFootnote.weight(.semibold))
                        .inFixedShape()
                        .foregroundStyle(light.ink)
                        .position(spot)
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    /// The lower edge of a plate that isn't there yet.
    private func arc(under sun: CGRect, in context: GraphicsContext) {
        let edge = Path { path in
            path.addArc(
                center: sun.center, radius: sun.width / 2, startAngle: .degrees(32), endAngle: .degrees(148),
                clockwise: false)
        }
        context.stroke(
            edge, with: .color(.white.opacity(0.95)), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [0.1, 8]))
    }
}

/// Where the plate is for each height.
struct KeptSunShape: Equatable {
    let room: PictureRoom
    let horizon: CGFloat
    let radius: CGFloat

    init(room: PictureRoom) {
        self.room = room
        horizon = room.isCard ? room.down(0.86) : room.foot - min(80, room.height * 0.16)
        radius = room.isCard ? room.height * 0.25 : min(112, room.height * 0.22)
    }

    /// At 0 half the plate and a little more still stands over the hills.
    func sun(_ height: Double) -> CGRect {
        let low = horizon - radius * 0.15
        let high = room.top + radius + (room.isCard ? room.height * 0.1 : 10)
        let share = CGFloat(min(max(height, -0.3), 1))
        return CGRect(center: CGPoint(x: room.size.width / 2, y: low - (low - high) * share), radius: radius)
    }

    /// Behind the hills.
    var down: CGRect {
        CGRect(center: CGPoint(x: room.size.width / 2, y: horizon + radius * 1.6), radius: radius)
    }

    /// Far enough down by morning for an arc to be clear of the plate.
    func sinks(from height: Double, to morning: Double) -> Bool { sun(morning).minY - sun(height).minY > 6 }

    /// Under the arc; nil on a card, and where the hills are.
    func label(under morning: Double) -> CGPoint? {
        let foot = sun(morning).maxY + 16
        return room.isCard || foot + 10 > horizon - radius * 0.3 ? nil : CGPoint(x: room.size.width / 2, y: foot)
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        KeptSun(height: 0.1, byMorning: -0.05, light: .dusk).frame(height: 150)
        KeptSun(height: 0.9, byMorning: 0.7, light: .day, place: .screen(covered: 180, words: 60))
    }
}
