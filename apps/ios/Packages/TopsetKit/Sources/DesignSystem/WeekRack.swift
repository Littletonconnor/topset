import SwiftUI

/// Everyone's weeks on one rack: a bar each with a plate for every week they
/// finished their plan, so a gap is a week that got away. Faces with their
/// names stand at one end and the count at the other. It says nothing to VoiceOver: the page reads each bar.
public struct WeekRack<Face: View>: View {
    private let bars: [WeekRackBar]
    private let light: TrailLight
    private let face: (String, CGFloat) -> Face

    /// How tall the rack is for this many people.
    public static func height(bars: Int) -> CGFloat { WeekRackShape(width: 0, bars: bars, weeks: 1).height }

    /// - Parameters:
    ///   - bars: whoever has the most weeks first.
    ///   - face: a person's round picture at the size it's given.
    public init(_ bars: [WeekRackBar], light: TrailLight, @ViewBuilder face: @escaping (String, CGFloat) -> Face) {
        self.bars = bars
        self.light = light
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = WeekRackShape(
                width: proxy.size.width, bars: bars.count, weeks: bars.first?.weeks.count ?? 0)
            ZStack(alignment: .topLeading) {
                Arriving { progress in
                    Canvas { context, _ in
                        let painter = WeekRackPainter(shape: shape, light: light, loaded: progress)
                        painter.posts(in: context)
                        for (index, bar) in bars.enumerated() { painter.bar(bar, at: index, in: context) }
                    }
                }
                ForEach(Array(bars.enumerated()), id: \.element.id) { index, bar in
                    VStack(spacing: 2) {
                        face(bar.id, shape.face).overlay { Circle().stroke(.white, lineWidth: 2) }
                        name(bar.name, isLarge: shape.name > 15).frame(height: shape.name)
                    }
                    .frame(width: 68)
                    .position(x: 36, y: shape.middle(index))
                    if bar.weeks.contains(true) {
                        count(bar.count).position(x: shape.width - 24, y: shape.middle(index))
                    }
                }
            }
        }
        .frame(height: Self.height(bars: bars.count))
        .accessibilityHidden(true)
    }

    private func name(_ name: String, isLarge: Bool) -> some View {
        Text(verbatim: name)
            .font(isLarge ? .topsetLabel : .topsetMicro)
            .onSky(.day)
            .dynamicTypeSize(...DynamicTypeSize.large)
            .maxLines(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 6)
            .background(.white.opacity(0.88), in: .capsule)
    }

    private func count(_ weeks: Int) -> some View {
        Text(verbatim: "\(weeks)")
            .font(.topsetTitle3)
            .monospacedDigit()
            .onSky(.day)
            .dynamicTypeSize(...DynamicTypeSize.large)
            .frame(width: 36, height: 30)
            .background(.white.opacity(0.88), in: .capsule)
    }
}

extension Landscape.Stage {
    /// The plate behind the middle of a rack that stands on the ground.
    public static func rack(bars: Int, foot: CGFloat) -> Self {
        let tall = WeekRackShape(width: 0, bars: bars, weeks: 1).height
        return .init(foot: foot, up: foot + tall / 2, radius: min(tall / 2, 96))
    }
}

/// Draws the posts, and a bar with its plates.
private struct WeekRackPainter {
    let shape: WeekRackShape
    let light: TrailLight
    /// How far the plates are on their way onto the bars, from 0 to 1.
    let loaded: Double

    func posts(in context: GraphicsContext) {
        for middle in shape.posts {
            let post = CGRect(x: middle - 6.5, y: 0, width: 13, height: shape.height)
            context.fill(
                Path(roundedRect: post, cornerRadius: 5),
                with: .linearGradient(
                    Gradient(colors: light.stand), startPoint: post.origin,
                    endPoint: CGPoint(x: post.maxX, y: post.minY)))
            context.fill(
                Path(roundedRect: CGRect(x: post.minX, y: 1, width: 1.6, height: post.height - 2), cornerRadius: 0.8),
                with: .color(light.rim))
            // The holes a hook goes in.
            for y in stride(from: CGFloat(12), to: shape.height - 6, by: 13) {
                context.fill(
                    Path(ellipseIn: CGRect(center: CGPoint(x: middle, y: y), radius: 1.9)),
                    with: .color(light.line.opacity(0.6)))
            }
        }
    }

    func bar(_ bar: WeekRackBar, at index: Int, in context: GraphicsContext) {
        let middle = shape.middle(index)
        let (from, to) = (shape.steel.lowerBound, shape.steel.upperBound)
        steel(CGRect(x: from, y: middle - 3, width: to - from, height: 6), in: context)
        steel(CGRect(x: from, y: middle - 10, width: 8, height: 20), in: context)
        if let last = bar.weeks.indices.last, !bar.weeks[last] {
            // This week isn't over, so its place waits for a plate.
            let place = shape.plate(bar: index, week: last)
            let outline = Path(roundedRect: place, cornerRadius: min(4.5, place.width * 0.3))
            context.fill(outline, with: .color(.white.opacity(0.35)))
            context.stroke(outline, with: .color(bar.color.fill), lineWidth: 1.4)
        }
        for (week, done) in bar.weeks.enumerated() where done {
            // The oldest week goes on first, along the bar from its far end.
            let share = Turns.share(week, of: bar.weeks.count, at: loaded)
            guard share > 0 else { continue }
            let place = shape.plate(bar: index, week: week)
            let plate = place.offsetBy(dx: (to - place.maxX) * (1 - share) * (1 - share), dy: 0)
            let outline = Path(roundedRect: plate, cornerRadius: min(4.5, plate.width * 0.3))
            context.fill(outline, with: .color(bar.color.fill))
            context.fill(
                outline,
                with: LandPainter.down(
                    [.white.opacity(0.42), .white.opacity(0.06), .black.opacity(0.02), .black.opacity(0.34)],
                    from: plate.minY, to: plate.maxY))
        }
    }

    private func steel(_ part: CGRect, in context: GraphicsContext) {
        context.fill(
            Path(roundedRect: part, cornerRadius: 3),
            with: LandPainter.down(
                [light.steel.bright, light.steel.face, light.steel.dark], from: part.minY, to: part.maxY))
    }
}

#Preview {
    WeekRack(
        [
            WeekRackBar(id: "M", name: "Maya", color: .green, weeks: (0..<13).map { $0 != 5 }),
            WeekRackBar(id: "Y", name: "You", color: .blue, weeks: (0..<13).map { $0 % 4 != 3 }),
        ], light: .day
    ) { id, size in FriendFace(id: id, name: id, size: size, color: .green) }
    .background { Landscape(light: .day, stage: .init(foot: 0)) }
}
