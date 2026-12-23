import SwiftUI

/// A block of training as a climb: the weeks done are the path walked, the
/// lifter stands on this week, the weeks to come are dotted ahead with their
/// easy weeks as dips, and a flag marks the end. Words go over the sky.
///
/// With `selected`, each week is a button that shows that week. Without it the
/// climb is one picture that says where the lifter is.
public struct BlockClimb<Marker: View>: View {
    private let weeks: Int
    private let easy: Set<Int>
    private let current: Int?
    private let done: Bool
    private let light: TrailLight
    private let selected: Binding<Int>?
    private let marker: Marker

    /// - Parameters:
    ///   - easy: the deload weeks, counting from 1.
    ///   - current: the week now, or nil before the first or once stopped.
    ///   - done: every week is behind the lifter, so the whole path is walked.
    ///   - marker: the lifter's face, 34 points.
    public init(
        weeks: Int, easy: Set<Int>, current: Int?, done: Bool = false, light: TrailLight,
        selected: Binding<Int>? = nil, @ViewBuilder marker: () -> Marker
    ) {
        self.weeks = max(weeks, 1)
        self.easy = easy
        self.current = current
        self.done = done
        self.light = light
        self.selected = selected
        self.marker = marker()
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = ClimbShape(size: proxy.size, weeks: ClimbShape.heights(weeks: weeks, easy: easy))
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    ClimbPainter(shape: shape, light: light, reached: reached).paint(in: context)
                }
                .accessibilityHidden(true)
                if let current, !done {
                    let point = shape.point(Double(current - 1))
                    TrailPin { marker }
                        .fixedSize()
                        .position(x: point.x, y: point.y - 28)
                        .accessibilityHidden(true)
                }
                HStack(spacing: 0) {
                    ForEach(1...weeks, id: \.self) { week in number(week) }
                }
            }
        }
        .clipped()
        .cue(.selection, trigger: selected?.wrappedValue)
    }

    /// How far along the path is walked, week 1 being 0; nil before it starts.
    private var reached: Double? { done ? Double(weeks) : current.map { Double($0 - 1) } }

    @ViewBuilder
    private func number(_ week: Int) -> some View {
        if let selected {
            Button {
                selected.wrappedValue = week
            } label: {
                label(week, on: week == selected.wrappedValue)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: spoken(week)))
            .accessibilityAddTraits(week == selected.wrappedValue ? .isSelected : [])
        } else {
            label(week, on: week == current).accessibilityHidden(true)
        }
    }

    /// The number at the foot of its week. The whole column takes the tap.
    private func label(_ week: Int, on: Bool) -> some View {
        Text(verbatim: "\(week)")
            .font(.topsetFootnote.weight(on ? .bold : .medium))
            .monospacedDigit()
            .foregroundStyle(on ? Color.black : .white)
            .frame(minWidth: 24, minHeight: 24)
            .background(on ? Color.white : .clear, in: .capsule)
            .inFixedShape()
            .padding(.bottom, Space.s2)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .contentShape(.rect)
    }

    private func spoken(_ week: Int) -> String {
        let deload = easy.contains(week) ? ", deload" : ""
        guard let current else { return "Week \(week)\(deload)" }
        let state = week < current ? ", done" : week == current ? ", this week" : ""
        return "Week \(week)\(state)\(deload)"
    }
}

/// Draws the sky, the far hills, the block's own land and the path over it.
private struct ClimbPainter {
    let shape: ClimbShape
    let light: TrailLight
    let reached: Double?

    private var width: CGFloat { shape.size.width }
    private var height: CGFloat { shape.size.height }

    func paint(in context: GraphicsContext) {
        context.fill(
            Path(CGRect(origin: .zero, size: shape.size)),
            with: .linearGradient(
                Gradient(colors: light.sky), startPoint: .zero, endPoint: CGPoint(x: 0, y: height * 0.8)))
        context.fill(
            Path(ellipseIn: CGRect(x: width - 62, y: 18, width: 38, height: 38)), with: .color(light.sun))
        let far = (0...40).map { step -> CGPoint in
            let turn = CGFloat(step) / 40
            return CGPoint(x: turn * width, y: height * (0.6 - 0.09 * sin(turn * 7.4 + 0.9) - 0.03 * sin(turn * 17)))
        }
        context.fill(land(under: far), with: .color(light.hills[0]))
        let ridge = shape.ridge(from: shape.ends.lowerBound, to: shape.ends.upperBound)
        context.fill(
            land(under: ridge),
            with: .linearGradient(
                Gradient(colors: [light.hills[1], light.climbFoot]),
                startPoint: CGPoint(x: 0, y: height * 0.42), endPoint: CGPoint(x: 0, y: height - 34)))
        path(in: context)
    }

    private func path(in context: GraphicsContext) {
        let last = Double(shape.weeks.count - 1)
        let start = reached ?? shape.ends.lowerBound
        if let reached {
            var walked = Path()
            walked.addLines(shape.ridge(from: shape.ends.lowerBound, to: min(reached, last)))
            context.stroke(walked, with: .color(.white), style: StrokeStyle(lineWidth: 4, lineCap: .round))
        }
        if start < last {
            var ahead = Path()
            ahead.addLines(shape.ridge(from: start, to: last))
            context.stroke(
                ahead, with: .color(.white.opacity(0.9)),
                style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [0.1, 6]))
        }
        for week in shape.weeks.indices {
            let point = shape.point(Double(week))
            let dot = Path(ellipseIn: CGRect(x: point.x - 4.5, y: point.y - 4.5, width: 9, height: 9))
            let behind = reached.map { Double(week) <= $0 } ?? false
            context.fill(dot, with: .color(behind ? .white : light.hills[2]))
            context.stroke(dot, with: .color(.white), lineWidth: 2)
        }
        flag(at: shape.point(last), in: context)
    }

    private func flag(at foot: CGPoint, in context: GraphicsContext) {
        var pole = Path()
        pole.move(to: CGPoint(x: foot.x, y: foot.y - 4))
        pole.addLine(to: CGPoint(x: foot.x, y: foot.y - 34))
        context.stroke(pole, with: .color(.white), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
        // Toward the block, so it is never cut off by the picture's edge.
        let cloth = Path { path in
            path.addLines([
                CGPoint(x: foot.x, y: foot.y - 35), CGPoint(x: foot.x - 17, y: foot.y - 29),
                CGPoint(x: foot.x, y: foot.y - 22),
            ])
            path.closeSubpath()
        }
        context.fill(cloth, with: .color(Palette.plateYellow))
    }

    private func land(under line: [CGPoint]) -> Path {
        Path { path in
            path.move(to: CGPoint(x: line.first?.x ?? 0, y: height))
            path.addLines(
                [CGPoint(x: line.first?.x ?? 0, y: height)] + line + [CGPoint(x: line.last?.x ?? 0, y: height)])
            path.closeSubpath()
        }
    }
}

#Preview {
    @Previewable @State var week = 3
    VStack(spacing: Space.s4) {
        BlockClimb(weeks: 8, easy: [4, 8], current: 3, light: .day, selected: $week) {
            Circle().fill(Palette.plateBlue).frame(width: 34, height: 34)
        }
        .frame(height: 210)
        BlockClimb(weeks: 12, easy: [6, 12], current: nil, light: .dusk) { EmptyView() }
            .frame(height: 210)
        BlockClimb(weeks: 4, easy: [], current: 4, done: true, light: .night) { EmptyView() }
            .frame(height: 210)
    }
}
