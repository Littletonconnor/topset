import SwiftUI

/// Body weight on a trail: a sand path from where a goal started to its flag,
/// as wide as a normal week's swing, and a blue disc for each week's average.
/// Its dates stand on the ground. It says nothing to VoiceOver: the words
/// beside it do.
public struct WeightTrail: View {
    /// A week's average, and how far along the trail it is, from 0 to 1.
    public struct Mark: Hashable, Sendable {
        public let along: Double
        public let value: Double

        public init(along: Double, value: Double) {
            self.along = along
            self.value = value
        }
    }

    /// The path: what it should weigh at each end, and how far either side is still on it.
    public struct Course: Hashable, Sendable {
        public let start: Double
        public let end: Double
        public let reach: Double

        public init(start: Double, end: Double, reach: Double) {
            self.start = start
            self.end = end
            self.reach = reach
        }
    }

    private let marks: [Mark]
    private let course: Course
    private let dates: (start: String, end: String)
    private let light: TrailLight

    public nonisolated static let height: CGFloat = 200

    /// - Parameters:
    ///   - marks: oldest first; the last is where the lifter is now.
    ///   - dates: the first day and the flag's.
    public init(
        marks: [Mark], course: Course, dates: (start: String, end: String), light: TrailLight = .init(at: .now)
    ) {
        self.marks = marks
        self.course = course
        self.dates = dates
        self.light = light
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = WeightTrailShape(size: proxy.size, marks: marks, course: course)
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in paint(shape, in: context) }
                label(Text(verbatim: dates.start), at: shape.across(0), in: shape)
                    .opacity(shape.now - shape.across(0) < Self.clear ? 0 : 1)
                label(Text("Now"), at: shape.now, in: shape)
                    .opacity(shape.across(1) - shape.now < Self.clear ? 0 : 1)
                label(Text(verbatim: dates.end), at: shape.across(1), in: shape)
            }
        }
        .frame(height: Self.height)
        .clipped()
        .accessibilityHidden(true)
    }

    /// Room two dates need between their middles.
    private static let clear: CGFloat = 62

    private func label(_ text: Text, at across: CGFloat, in shape: WeightTrailShape) -> some View {
        text.font(.topsetFootnote.weight(.semibold))
            .foregroundStyle(.white)
            .inFixedShape()
            .fixedSize()
            .position(
                x: min(max(across, 34), shape.size.width - 34), y: shape.size.height - WeightTrailShape.ground / 2)
    }

    private func paint(_ shape: WeightTrailShape, in context: GraphicsContext) {
        let size = shape.size
        let sun = CGRect(x: size.width * 0.72, y: size.height * 0.2, width: 58, height: 58)
        let painter = LandPainter(size: size, light: light, sun: sun)
        painter.sky(in: context)
        painter.mountains(.init(peaks: LandPainter.far, inks: light.far, foot: size.height), in: context)
        painter.haze(foot: size.height * 0.9, height: size.height * 0.5, opacity: 0.55, in: context)
        SandTrail(line: shape.path, width: shape.width).paint(on: size, light: light, sun: sun, in: context)
        let floor = CGRect(
            x: 0, y: size.height - WeightTrailShape.ground, width: size.width, height: WeightTrailShape.ground)
        context.fill(Path(floor), with: .color(light.ground))
        flag(at: shape.point(1, course.end), in: context)
        for mark in marks.dropLast() { disc(at: shape.point(mark), radius: 4.5, rim: 2, in: context) }
        if let last = marks.last { disc(at: shape.point(last), radius: 7.5, rim: 3, in: context) }
        painter.grain(in: context)
    }

    private func disc(at point: CGPoint, radius: CGFloat, rim: CGFloat, in context: GraphicsContext) {
        let circle = { (radius: CGFloat) in
            Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
        }
        context.fill(circle(radius + rim), with: .color(.white))
        context.fill(circle(radius), with: .color(Palette.accent))
    }

    private func flag(at foot: CGPoint, in context: GraphicsContext) {
        let top = foot.y - 34
        let pole = Path { path in
            path.move(to: foot)
            path.addLine(to: CGPoint(x: foot.x, y: top))
        }
        let corners: [(CGFloat, CGFloat)] = [(0, 0), (-22, 0), (-17, 7), (-22, 14), (0, 14)]
        let cloth = corners.map { CGPoint(x: foot.x + $0.0, y: top + $0.1) }
        context.stroke(pole, with: .color(light.ground), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        context.fill(LandPainter.shape(cloth), with: .color(Palette.accent))
    }
}

/// Where everything on a weight trail goes.
struct WeightTrailShape {
    let size: CGSize
    private let marks: [WeightTrail.Mark]
    private let course: WeightTrail.Course
    /// The weight at the bottom of the picture and points for each pound.
    private let lowest: Double
    private let scale: CGFloat

    /// The strip the dates stand on.
    static let ground: CGFloat = 28
    /// Room over the trail for the flag.
    private static let sky: CGFloat = 50
    private static let edge: CGFloat = 30
    /// The least the picture covers, so a level trail isn't as thick as the picture.
    private static let leastCover = 9.0

    init(size: CGSize, marks: [WeightTrail.Mark], course: WeightTrail.Course) {
        self.size = size
        self.marks = marks
        self.course = course
        let ends = [course.start, course.end]
        let low = (ends.map { $0 - course.reach } + marks.map(\.value)).min() ?? 0
        let high = (ends.map { $0 + course.reach } + marks.map(\.value)).max() ?? 0
        let extra = max(0, Self.leastCover - (high - low))
        lowest = low - extra / 2
        scale = (size.height - Self.ground - Self.sky - 14) / CGFloat(high - low + extra)
    }

    func across(_ along: Double) -> CGFloat { Self.edge + CGFloat(along) * (size.width - Self.edge * 2) }

    func point(_ along: Double, _ value: Double) -> CGPoint {
        CGPoint(x: across(along), y: size.height - Self.ground - 14 - CGFloat(value - lowest) * scale)
    }

    func point(_ mark: WeightTrail.Mark) -> CGPoint { point(mark.along, mark.value) }

    /// Where the lifter is, across.
    var now: CGFloat { across(marks.last?.along ?? 0) }

    /// How thick the trail is drawn.
    var width: CGFloat { CGFloat(course.reach * 2) * scale }

    /// The middle of the trail: level to its start, along the course, and level past the flag.
    var path: [CGPoint] {
        let (start, end) = (point(0, course.start), point(1, course.end))
        return [CGPoint(x: -4, y: start.y), start, end, CGPoint(x: size.width + 8, y: end.y)]
    }
}

#Preview {
    VStack(spacing: Space.s4) {
        ForEach(TrailLight.allCases, id: \.self) { light in
            WeightTrail(
                marks: [180.4, 180.9, 181.3, 181.8, 182.3].enumerated().map { index, value in
                    .init(along: Double(index) / 12, value: value)
                },
                course: .init(start: 180.2, end: 185.7, reach: 1.4), dates: ("Nov 30", "Feb 22"), light: light
            )
            .clipShape(.rect(cornerRadius: Radius.xl))
        }
    }
    .padding()
}
