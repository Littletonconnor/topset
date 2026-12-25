import SwiftUI

/// A tug of war in front of the plate in the sky: everyone on their side of
/// one rope, which has moved toward whoever is ahead. Each stands under a pin
/// with their own face. It says nothing to VoiceOver: the words beside it do.
public struct TugOfWar<Face: View>: View {
    private let left: [String]
    private let right: [String]
    private let pull: Double
    private let me: String?
    private let light: TrailLight
    private let place: PicturePlace
    private let face: (String, CGFloat) -> Face

    /// - Parameters:
    ///   - left: who pulls to the left, by id, the nearest to the middle first.
    ///   - pull: from -1, all the way to the left, to 1.
    ///   - me: whose pin has the blue ring.
    ///   - face: a person's round picture at the size it's given.
    public init(
        left: [String], right: [String], pull: Double, me: String?, light: TrailLight, place: PicturePlace = .card,
        @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        self.left = left
        self.right = right
        self.pull = pull
        self.me = me
        self.light = light
        self.place = place
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = TugShape(
                left: left.count, right: right.count, room: PictureRoom(proxy.size, place: place))
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    FieldPainter(size: size, light: light, horizon: shape.horizon, sun: shape.sun).paint(in: context)
                    TugPainter(shape: shape, light: light).line(in: context)
                    LandPainter(size: size, light: light, sun: .zero).grain(in: context)
                }
                ZStack(alignment: .topLeading) {
                    Canvas { context, _ in TugPainter(shape: shape, light: light).tails(in: context) }
                    people(in: shape)
                    Canvas { context, _ in TugPainter(shape: shape, light: light).rope(in: context) }
                    pins(in: shape)
                }
                .offset(x: shape.moved(pull))
            }
        }
        .clipped()
        .motion(.layout, value: pull)
        .accessibilityHidden(true)
    }

    private func side(_ side: PartnerSide) -> [String] { side == .me ? left : right }

    private func people(in shape: TugShape) -> some View {
        ForEach(PartnerSide.allCases, id: \.self) { side in
            // The furthest back is drawn first, so nearer lifters stand in front.
            ForEach(Array(self.side(side).enumerated()).reversed(), id: \.element) { index, _ in
                Partner(
                    side: side, light: light, unit: shape.unit, ground: shape.feet(side, index), lean: TugShape.lean)
            }
        }
    }

    private func pins(in shape: TugShape) -> some View {
        ForEach(PartnerSide.allCases, id: \.self) { side in
            ForEach(Array(self.side(side).enumerated()).reversed(), id: \.element) { index, id in
                let head = Partner.head(
                    side, ground: shape.feet(side, index), unit: shape.unit, lean: TugShape.lean)
                TrailPin(light: light, faceSize: shape.faceSize, mine: id == me) { face(id, shape.faceSize) }
                    .position(TrailPin<Face>.middle(tip: head, faceSize: shape.faceSize))
            }
        }
    }
}

/// Draws the rope, its red ribbon and the line on the ground.
private struct TugPainter {
    let shape: TugShape
    let light: TrailLight

    private static let fibre = TrailLight.color(0xE9D3A6)
    private static let twist = TrailLight.color(0x8A6A3A).opacity(0.55)

    /// Chalked where the ribbon started.
    func line(in context: GraphicsContext) {
        let (middle, ground, unit) = (shape.middle, shape.ground, shape.unit)
        context.fill(
            LandPainter.shape([
                CGPoint(x: middle - 3 * unit, y: ground - 9 * unit),
                CGPoint(x: middle + 3 * unit, y: ground - 9 * unit),
                CGPoint(x: middle + 5.5 * unit, y: ground + 13 * unit),
                CGPoint(x: middle - 5.5 * unit, y: ground + 13 * unit),
            ]), with: .color(.white.opacity(0.9)))
    }

    /// Behind the last on each side, so they go under the lifters.
    func tails(in context: GraphicsContext) {
        for side in PartnerSide.allCases { hemp(LandCurve.path(through: shape.tail(side)), in: context) }
    }

    func rope(in context: GraphicsContext) {
        let from = shape.hands(.me, max(0, shape.left - 1))
        let to = shape.hands(.friend, max(0, shape.right - 1))
        hemp(
            Path { path in
                path.move(to: from)
                path.addLine(to: to)
            }, in: context)
        for (side, count) in [(PartnerSide.me, shape.left), (.friend, shape.right)] {
            for index in 0..<count { fist(at: shape.hands(side, index), in: context) }
        }
        ribbon(in: context)
    }

    private func hemp(_ path: Path, in context: GraphicsContext) {
        let unit = shape.unit
        var raised = context
        raised.addFilter(.shadow(color: light.shadow.opacity(0.4), radius: 2, y: 2))
        raised.stroke(path, with: .color(light.line), style: StrokeStyle(lineWidth: 6 * unit, lineJoin: .round))
        context.stroke(path, with: .color(Self.fibre), style: StrokeStyle(lineWidth: 4.6 * unit, lineJoin: .round))
        context.stroke(
            path, with: .color(Self.twist), style: StrokeStyle(lineWidth: 4.6 * unit, dash: [2 * unit, 4.5 * unit]))
    }

    /// Hands closed over the rope.
    private func fist(at hands: CGPoint, in context: GraphicsContext) {
        let body = light.lifter.body
        context.fill(
            Path(ellipseIn: CGRect(center: hands, radius: 6 * shape.unit)), with: .color(light.line))
        context.fill(
            Path(ellipseIn: CGRect(center: hands, radius: 4.9 * shape.unit)),
            with: .color(Color(red: body.x, green: body.y, blue: body.z)))
    }

    private func ribbon(in context: GraphicsContext) {
        let (unit, middle, height) = (shape.unit, shape.middle, shape.rope)
        let red = PlateColor.red.fill
        context.fill(
            Path(
                roundedRect: CGRect(x: middle - 4 * unit, y: height - 4.5 * unit, width: 8 * unit, height: 9 * unit),
                cornerRadius: 2 * unit), with: .color(red))
        let ends: [(CGFloat, CGFloat)] = [(-3.4, 3), (3.4, 3), (7, 31), (1, 26), (-5, 32)]
        context.fill(
            LandPainter.shape(ends.map { CGPoint(x: middle + $0.0 * unit, y: height + $0.1 * unit) }),
            with: .linearGradient(
                Gradient(colors: [red, red.mix(with: light.shadow, by: 0.2), red]),
                startPoint: CGPoint(x: middle - 6 * unit, y: height), endPoint: CGPoint(x: middle + 7 * unit, y: height)
            ))
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        TugOfWar(left: ["a"], right: ["b"], pull: -0.75, me: "a", light: .day) { id, size in
            Circle().fill(id == "a" ? Palette.plateBlue : Palette.plateRed).frame(width: size, height: size)
        }
        .frame(height: 150)
        TugOfWar(
            left: ["a", "b"], right: ["c", "d", "e"], pull: 0.7, me: "a", light: .dusk,
            place: .screen(covered: 180, words: 60)
        ) { _, size in Circle().fill(Palette.plateRed).frame(width: size, height: size) }
    }
}
