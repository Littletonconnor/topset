import SwiftUI

/// Everyone in a hang on one bar, side by side in front of the plate in the
/// sky, each under a pin with their own face. It says nothing to VoiceOver: the words beside it do.
public struct BarHang<Face: View>: View {
    private let hangers: [String]
    private let me: String?
    private let light: TrailLight
    private let place: PicturePlace
    private let face: (String, CGFloat) -> Face

    /// - Parameters:
    ///   - hangers: who hangs, by id, from the left. The bar has room for `BarHangShape.most`.
    ///   - me: whose pin has the blue ring.
    ///   - face: a person's round picture at the size it's given.
    public init(
        hangers: [String], me: String?, light: TrailLight, place: PicturePlace = .card,
        @ViewBuilder face: @escaping (String, CGFloat) -> Face
    ) {
        self.hangers = Array(hangers.prefix(BarHangShape.most))
        self.me = me
        self.light = light
        self.place = place
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = BarHangShape(room: PictureRoom(proxy.size, place: place), count: hangers.count)
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    FieldPainter(size: size, light: light, horizon: shape.horizon, sun: shape.sun).paint(in: context)
                    BarFramePainter(shape: shape, light: light).posts(in: context)
                    LandPainter(size: size, light: light, sun: .zero).grain(in: context)
                }
                ForEach(Array(hangers.enumerated()), id: \.element) { index, _ in
                    LitLifter(drawing: BarHangShape.drawing, light: light, layout: shape.lifter(index))
                        // The drawing has a short bar of its own, which the long one takes the place of.
                        .mask { shape.outline(index) }
                }
                Canvas { context, _ in
                    BarFramePainter(shape: shape, light: light).bar(over: hangers.count, in: context)
                }
                ForEach(Array(hangers.enumerated()), id: \.element) { index, id in
                    TrailPin(light: light, faceSize: shape.faceSize, mine: id == me) { face(id, shape.faceSize) }
                        .position(
                            TrailPin<Face>.middle(
                                tip: CGPoint(x: shape.across(index), y: shape.bar - 7 * shape.unit),
                                faceSize: shape.faceSize))
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}

/// Draws the posts, the bar and the hands on it.
private struct BarFramePainter {
    let shape: BarHangShape
    let light: TrailLight

    func posts(in context: GraphicsContext) {
        let (unit, middle) = (shape.unit, shape.size.width / 2)
        let ink = light.near.shade.mix(with: light.line, by: 0.45)
        for side in [CGFloat(-1), 1] {
            let x = middle + side * shape.half
            let post = CGRect(
                x: x - 6 * unit, y: shape.bar - 10 * unit, width: 12 * unit,
                height: shape.ground - shape.bar + 12 * unit)
            context.fill(
                Path(roundedRect: post, cornerRadius: 4 * unit),
                with: .linearGradient(
                    Gradient(colors: [ink.mix(with: .white, by: 0.25), ink, light.line]),
                    startPoint: CGPoint(x: post.minX, y: 0), endPoint: CGPoint(x: post.maxX, y: 0)))
            context.fill(
                Path(
                    roundedRect: CGRect(x: x - 20 * unit, y: shape.ground, width: 40 * unit, height: 6 * unit),
                    cornerRadius: 3 * unit), with: .color(ink))
        }
    }

    func bar(over count: Int, in context: GraphicsContext) {
        let unit = shape.unit
        let rod = CGRect(
            x: shape.size.width / 2 - shape.half - 12 * unit, y: shape.bar - 4 * unit,
            width: (shape.half + 12 * unit) * 2, height: 8 * unit)
        context.fill(
            Path(roundedRect: rod, cornerRadius: 4 * unit),
            with: LandPainter.down([light.steel.bright, light.steel.dark], from: rod.minY, to: rod.maxY))
        for index in 0..<count {
            let side = shape.lifter(index).figure
            for hand in [CGFloat(-1), 1] {
                let middle = CGPoint(x: shape.across(index) + hand * side * 0.0785, y: shape.bar)
                for (radius, color) in [(0.03, light.line), (0.024, light.near.shade)] {
                    context.fill(
                        Path(ellipseIn: CGRect(center: middle, radius: side * radius)), with: .color(color))
                }
            }
        }
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        BarHang(hangers: ["a", "b"], me: "a", light: .day, place: .underWords(height: 140)) { _, size in
            Circle().fill(Palette.plateRed).frame(width: size, height: size)
        }
        .frame(width: 224, height: 212)
        BarHang(hangers: ["a", "b"], me: "a", light: .dusk, place: .screen(covered: 180, words: 100)) { _, size in
            Circle().fill(Palette.plateRed).frame(width: size, height: size)
        }
    }
}
