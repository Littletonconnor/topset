import SwiftUI

/// The pins with their newest plates part of the way down.
struct LandingPins: View, Animatable {
    let painter: PlatePinsPainter
    var landing: Double

    var animatableData: Double {
        get { landing }
        set { landing = newValue }
    }

    var body: some View {
        let now = landing
        return Canvas { context, _ in painter.paint(at: now, in: context) }
    }
}

/// Draws each pin and the plates on it.
struct PlatePinsPainter {
    let shape: PlatePinsShape
    let pins: [PlatePins.Pin]
    let before: [PlatePins.Pin]
    let light: TrailLight

    /// White, for what is still to come.
    private static let ahead = Gradient(stops: [
        .init(color: TrailLight.color(0xB3C0C9), location: 0), .init(color: TrailLight.color(0xEEF3F6), location: 0.1),
        .init(color: .white, location: 0.32), .init(color: TrailLight.color(0xEEF3F6), location: 0.6),
        .init(color: TrailLight.color(0xB3C0C9), location: 1),
    ])

    func paint(at landing: Double, in context: GraphicsContext) {
        let resting = pins.indices.map { index in
            before.indices.contains(index) ? min(before[index].landed, pins[index].landed) : 0
        }
        let down = StackLanding(before: resting, done: pins.map(\.landed), progress: landing)
        for index in pins.indices {
            post(index, in: context)
            for (place, plate) in pins[index].plates.enumerated() {
                let rect = shape.plate(index, place, isEasy: pins[index].isEasy)
                let over = plate == .ahead ? 0 : down.height(week: index + 1, place: place)
                // What it lands on, until it does.
                if over > 0, let was = plateBefore(index, place) { draw(was, in: rect, context) }
                if over < 1 {
                    draw(plate, in: rect.offsetBy(dx: 0, dy: -CGFloat(over) * shape.height), context)
                }
            }
        }
    }

    private func plateBefore(_ index: Int, _ place: Int) -> PlatePins.Plate? {
        guard before.indices.contains(index), before[index].plates.indices.contains(place) else { return nil }
        return before[index].plates[place]
    }

    private func post(_ index: Int, in context: GraphicsContext) {
        let post = shape.post(index)
        let steel = light.steel
        let line = Path(roundedRect: post, cornerRadius: post.width / 2)
        context.fill(
            line,
            with: .linearGradient(
                Gradient(colors: [steel.face, steel.bright, steel.dark]), startPoint: CGPoint(x: post.minX, y: 0),
                endPoint: CGPoint(x: post.maxX, y: 0)))
        context.stroke(line, with: .color(Self.edge.opacity(0.5)), lineWidth: 0.7)
        context.fill(Path(roundedRect: shape.base(index), cornerRadius: 2), with: .color(light.line))
    }

    private func draw(_ plate: PlatePins.Plate, in rect: CGRect, _ context: GraphicsContext) {
        let outline = Path(roundedRect: rect, cornerRadius: min(4.5, rect.height * 0.36, rect.width * 0.3))
        switch plate {
        case .done: StackPainter.fill(outline, in: rect, in: context)
        case .best: StackPainter.fill(outline, in: rect, StackPainter.addedPlate, in: context)
        case .ahead:
            context.fill(
                outline,
                with: .linearGradient(
                    Self.ahead, startPoint: CGPoint(x: rect.minX, y: 0), endPoint: CGPoint(x: rect.maxX, y: 0)))
        }
        context.stroke(outline, with: .color(Self.edge.opacity(0.6)), lineWidth: 0.8)
    }

    private static let edge = TrailLight.color(0x082234)
}
