import SwiftUI

/// Someone on the trail, as far along as they have walked and run.
public struct TrailWalker: Identifiable, Equatable, Sendable {
    public let id: String
    public let metres: Double

    public init(id: String, metres: Double) {
        self.id = id
        self.metres = metres
    }
}

/// The week's trail from the side: hills in the light of the hour, and
/// everyone's face as far along as they have walked and run since Monday.
/// The words over it are the caller's, set in `TrailLight`'s ink. It says
/// nothing to VoiceOver: the words beside it do.
public struct TrailStrip<Face: View>: View {
    private let walkers: [TrailWalker]
    private let light: TrailLight
    private let faceSize: CGFloat
    private let face: (TrailWalker) -> Face

    /// - Parameters:
    ///   - faceSize: the size `face` draws itself.
    ///   - face: a person's round picture.
    public init(
        walkers: [TrailWalker], light: TrailLight, faceSize: CGFloat, @ViewBuilder face: @escaping (TrailWalker) -> Face
    ) {
        // The furthest is drawn first, so a face never hides the pointer of the one before it.
        self.walkers = walkers.sorted { ($0.metres, $0.id) > ($1.metres, $1.id) }
        self.light = light
        self.faceSize = faceSize
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = TrailShape(size: proxy.size, furthest: walkers.first?.metres ?? 0)
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in TrailPainter(shape: shape, light: light).paint(in: context) }
                ForEach(walkers) { walker in
                    let across = shape.across(walker.metres)
                    TrailPin { face(walker) }
                        .fixedSize()
                        .position(x: across, y: shape.path(at: across) - TrailPin<Face>.height(faceSize) / 2 - 2)
                }
            }
        }
        .motion(.layout, value: walkers)
        .accessibilityHidden(true)
    }
}

/// A face with a point under it that touches the path.
struct TrailPin<Face: View>: View {
    @ViewBuilder let face: Face

    /// How tall the pin is for a face this size.
    static func height(_ faceSize: CGFloat) -> CGFloat { faceSize + 4 + 7 }

    var body: some View {
        VStack(spacing: -1) {
            face.padding(2).background(.white, in: .circle)
            Path { path in
                path.move(to: .zero)
                path.addLine(to: CGPoint(x: 14, y: 0))
                path.addLine(to: CGPoint(x: 7, y: 8))
                path.closeSubpath()
            }
            .fill(.white)
            .frame(width: 14, height: 8)
        }
        .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
    }
}

/// Draws the scenery and the path.
private struct TrailPainter {
    let shape: TrailShape
    let light: TrailLight

    private var width: CGFloat { shape.size.width }
    private var height: CGFloat { shape.size.height }

    func paint(in context: GraphicsContext) {
        sky(in: context)
        for index in 0..<2 {
            context.fill(ground { shape.ridge(index, at: $0) }, with: .color(light.hills[index]))
        }
        context.fill(ground { shape.path(at: $0) + 4 }, with: .color(light.hills[2]))
        trees(in: context)
        path(in: context)
    }

    private func sky(in context: GraphicsContext) {
        context.fill(
            Path(CGRect(origin: .zero, size: shape.size)),
            with: .linearGradient(
                Gradient(colors: light.sky), startPoint: .zero, endPoint: CGPoint(x: 0, y: height)))
        if light == .night {
            let stars: [(CGFloat, CGFloat)] = [(0.33, 0.09), (0.45, 0.2), (0.58, 0.08), (0.7, 0.16), (0.52, 0.32)]
            for (x, y) in stars {
                let star = CGRect(x: width * x, y: height * y, width: 2.4, height: 2.4)
                context.fill(Path(ellipseIn: star), with: .color(.white.opacity(0.75)))
            }
        }
        let radius = height * 0.09
        let sun = CGRect(x: width * 0.9 - radius, y: height * 0.2 - radius, width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: sun), with: .color(light.sun))
    }

    /// Everything under a line across the picture.
    private func ground(_ line: (CGFloat) -> CGFloat) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 0, y: height))
            for x in stride(from: 0, through: width + 8, by: 6) { path.addLine(to: CGPoint(x: x, y: line(x))) }
            path.addLine(to: CGPoint(x: width + 8, y: height))
            path.closeSubpath()
        }
    }

    private func trees(in context: GraphicsContext) {
        let planted: [(CGFloat, CGFloat)] = [(0.07, 0.8), (0.3, 0.6), (0.47, 1), (0.66, 0.7), (0.93, 0.9)]
        for (place, size) in planted {
            let x = width * place
            let y = shape.path(at: x) + height * 0.17
            let unit = size * height / 190
            let tree = Path { path in
                path.move(to: CGPoint(x: x, y: y - 20 * unit))
                path.addLine(to: CGPoint(x: x + 8 * unit, y: y))
                path.addLine(to: CGPoint(x: x - 8 * unit, y: y))
                path.closeSubpath()
            }
            context.fill(tree, with: .color(light.hills[1]))
        }
    }

    /// Solid as far as anyone has been, dotted beyond.
    private func path(in context: GraphicsContext) {
        let ahead = StrokeStyle(lineWidth: 3, lineCap: .round, dash: [1, 8])
        context.stroke(line(to: width + 10), with: .color(.white), style: ahead)
        guard shape.furthest > 0 else { return }
        let walked = StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
        context.stroke(line(to: shape.across(shape.furthest)), with: .color(.white), style: walked)
    }

    private func line(to end: CGFloat) -> Path {
        Path { path in
            path.move(to: CGPoint(x: -6, y: shape.path(at: -6)))
            for x in stride(from: 0, to: end, by: 5) { path.addLine(to: CGPoint(x: x, y: shape.path(at: x))) }
            path.addLine(to: CGPoint(x: end, y: shape.path(at: end)))
        }
    }
}

extension View {
    /// Words over the trail, in the ink its sky needs.
    public func trailInk(_ light: TrailLight) -> some View { foregroundStyle(light.ink) }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            TrailStrip(
                walkers: [
                    .init(id: "a", metres: 3700), .init(id: "b", metres: 10_300), .init(id: "c", metres: 14_800),
                ],
                light: light, faceSize: 36
            ) { _ in Circle().fill(Palette.plateRed).frame(width: 36, height: 36) }
            .frame(height: 150)
        }
    }
}
