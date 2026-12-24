import SwiftUI

/// One person's gain on a lift since the start.
public struct GainLine: Identifiable, Equatable, Sendable {
    public struct Point: Equatable, Sendable {
        /// How far through the time it is, 0 to 1.
        public let along: Double
        /// Percent above the start.
        public let gain: Double

        public init(along: Double, gain: Double) {
            self.along = along
            self.gain = gain
        }

        /// Where everyone begins.
        public static let start = Point(along: 0, gain: 0)
    }

    public let id: String
    public let color: PlateColor
    /// Oldest first.
    public let points: [Point]

    public init(id: String, color: PlateColor, points: [Point]) {
        self.id = id
        self.color = color
        self.points = points.isEmpty ? [.start] : points
    }
}

/// Two people's gains on one lift, from the same start: a line each with
/// their face at its end, so the higher face is winning. Percent, never a
/// weight. It says nothing to VoiceOver: the words beside it do.
public struct GainLines<Face: View>: View {
    private let lines: [GainLine]
    private let dates: (from: String, to: String)?
    private let faceSize: CGFloat
    private let face: (GainLine) -> Face

    /// - Parameters:
    ///   - lines: the lifter's first, which is drawn in front.
    ///   - dates: the first and last day under the lines, with percent beside them; nil for a small picture.
    ///   - faceSize: the size `face` draws itself.
    public init(
        lines: [GainLine], dates: (from: String, to: String)? = nil, faceSize: CGFloat = 34,
        @ViewBuilder face: @escaping (GainLine) -> Face
    ) {
        self.lines = lines
        self.dates = dates
        self.faceSize = faceSize
        self.face = face
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = GainShape(size: proxy.size, lines: lines, faceSize: faceSize, labelled: dates != nil)
            ZStack(alignment: .topLeading) {
                if dates != nil { grid(shape) }
                ForEach(lines.reversed()) { line in
                    Path { path in path.addLines(line.points.map(shape.point)) }
                        .stroke(
                            line.color == .black ? Palette.ink3 : line.color.fill,
                            style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                }
                ForEach(lines.reversed()) { line in
                    face(line)
                        .background { Circle().inset(by: -2.5).fill(Palette.surface1) }
                        .fixedSize()
                        .position(shape.end(of: line))
                }
            }
        }
        .motion(.layout, value: lines)
        .accessibilityHidden(true)
    }

    private func grid(_ shape: GainShape) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(shape.ticks, id: \.self) { tick in
                let height = shape.point(.init(along: 0, gain: tick)).y
                Path { path in
                    path.move(to: CGPoint(x: shape.left, y: height))
                    path.addLine(to: CGPoint(x: shape.right, y: height))
                }
                .stroke(Palette.separator, style: StrokeStyle(lineWidth: 1, dash: tick == 0 ? [] : [2, 5]))
                Text(verbatim: tick == 0 ? "0%" : "+\(Int(tick))%")
                    .position(x: shape.size.width - 24, y: height)
            }
            if let dates {
                HStack {
                    Text(verbatim: dates.from)
                    Spacer()
                    Text(verbatim: dates.to)
                }
                .padding(.leading, shape.left)
                .padding(.trailing, shape.size.width - shape.right)
                .frame(width: shape.size.width, height: 24)
                .offset(y: shape.size.height - 24)
            }
        }
        .font(.topsetFootnote)
        .monospacedDigit()
        .inFixedShape()
        .foregroundStyle(Palette.ink2)
    }
}

#Preview {
    GainLines(
        lines: [
            .init(
                id: "a", color: .blue, points: [.start, .init(along: 0.25, gain: 1.1), .init(along: 0.6, gain: 3.2)]),
            .init(id: "b", color: .red, points: [.start, .init(along: 0.25, gain: 1.4), .init(along: 0.6, gain: 1.9)]),
        ], dates: ("Dec 7", "Jan 3")
    ) { line in Circle().fill(line.color.fill).frame(width: 34, height: 34) }
    .frame(height: 300)
    .cardSurface()
}
