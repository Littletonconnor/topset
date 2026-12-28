import SwiftUI

/// Draws the sky with its plate, the far mountains, and a week's loading pins standing on the ground: a plate
/// in its owner's colour for each workout done, and a dashed outline for each one to do.
struct PinPainter {
    let shape: PinShape
    let pins: [WeekPin]
    let light: TrailLight
    /// How far the plates have come down onto the pins, from 0 to 1.
    var landing = 1.0

    private var size: CGSize { shape.size }

    private static let mountains = [
        Peak(0.05, 0.62, 0.35, 0.4), Peak(0.36, 0.7, 0.4, 0.4), Peak(0.98, 0.6, 0.35, 0.4),
    ]
    /// The light on a plate's top edge and the shade under its bottom one.
    private static let edges = Gradient(stops: [
        .init(color: .white.opacity(0.42), location: 0), .init(color: .white.opacity(0.08), location: 0.12),
        .init(color: .white.opacity(0), location: 0.3), .init(color: .black.opacity(0), location: 0.76),
        .init(color: .black.opacity(0.26), location: 1),
    ])

    /// Behind the middle of the pins, in the sky the words leave.
    private var sun: CGRect {
        CGRect(
            center: CGPoint(x: size.width / 2, y: shape.top + (shape.ground - shape.top) * 0.46),
            radius: min(size.width * 0.36, (shape.ground - shape.top) * 0.4))
    }

    func paint(in context: GraphicsContext) {
        let painter = LandPainter(size: size, light: light, sun: sun)
        painter.sky(depth: shape.ground, in: context)
        // The mountains stand on the pins' ground, wherever the panel leaves it.
        let peaks = Self.mountains.map { Peak($0.x, $0.y * shape.ground / max(size.height, 1), $0.left, $0.right) }
        painter.mountains(.init(peaks: peaks, inks: light.far, foot: shape.ground + 4), in: context)
        painter.haze(foot: shape.ground, height: shape.ground * 0.3, opacity: 0.5, in: context)
        painter.ground(
            under: { shape.ground + 1.5 * sin($0 / max(size.width, 1) * 6) }, from: shape.ground, in: context)
        for index in pins.indices { stand(index, in: context) }
        painter.grain(in: context)
    }

    private func stand(_ index: Int, in context: GraphicsContext) {
        let middle = shape.across(index)
        let wide = shape.plate.width
        context.fill(
            Path(
                ellipseIn: CGRect(
                    x: middle - wide * 0.56, y: shape.ground - wide * 0.03, width: wide * 1.12, height: wide * 0.1)),
            with: .color(light.shadow.opacity(0.4)))
        context.fill(
            Path(
                roundedRect: CGRect(x: middle - wide * 0.38, y: shape.ground - 5, width: wide * 0.76, height: 7),
                cornerRadius: 3.5), with: .color(light.line))
        let steel = light.steel
        context.fill(
            Path(
                roundedRect: CGRect(x: middle - 3, y: shape.tip, width: 6, height: shape.ground - shape.tip),
                cornerRadius: 3),
            with: .linearGradient(
                Gradient(colors: [steel.face, steel.bright, steel.dark]), startPoint: CGPoint(x: middle - 3, y: 0),
                endPoint: CGPoint(x: middle + 3, y: 0)))
        let done = pins.map { $0.places.count(where: \.isDone) }
        let falls = StackLanding(before: [], done: done, progress: landing)
        var order = 0
        for (place, workout) in pins[index].places.enumerated() {
            let rect = shape.plate(pin: index, place: place)
            if workout.isDone {
                let over = falls.height(week: index + 1, place: order)
                order += 1
                guard over < 1 else { continue }
                plate(
                    rect.offsetBy(dx: 0, dy: -over * (rect.minY - shape.tip + rect.height)), color: pins[index].color,
                    in: context)
            } else if pins[index].owner != .open {
                empty(rect, in: context)
            }
        }
    }

    private func plate(_ rect: CGRect, color: PlateColor, in context: GraphicsContext) {
        let outline = Path(roundedRect: rect, cornerRadius: shape.corner)
        let ink = color.fill
        context.fill(
            outline,
            with: .linearGradient(
                Gradient(stops: [
                    .init(color: ink.mix(with: .white, by: 0.22), location: 0), .init(color: ink, location: 0.18),
                    .init(color: ink, location: 0.82), .init(color: ink.mix(with: .black, by: 0.24), location: 1),
                ]), startPoint: CGPoint(x: rect.minX, y: rect.midY), endPoint: CGPoint(x: rect.maxX, y: rect.midY)))
        context.fill(
            outline,
            with: .linearGradient(
                Self.edges, startPoint: CGPoint(x: rect.midX, y: rect.minY),
                endPoint: CGPoint(x: rect.midX, y: rect.maxY)))
    }

    private func empty(_ rect: CGRect, in context: GraphicsContext) {
        let outline = Path(roundedRect: rect.insetBy(dx: 1, dy: 1), cornerRadius: shape.corner)
        context.fill(outline, with: .color(light.emptyPlace))
        context.stroke(
            outline, with: .color(light.ink.opacity(0.6)), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
    }
}

extension TrailLight {
    /// An empty place on a pin: see-through, and even enough behind a workout's name to read it.
    fileprivate var emptyPlace: Color {
        switch self {
        case .day: .white.opacity(0.68)
        case .dusk: Self.color(0x1B1440).opacity(0.66)
        case .night: Self.color(0x0B1740).opacity(0.66)
        }
    }
}
