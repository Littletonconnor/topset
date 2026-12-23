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
                    let across = TrailPin<Marker>.across(point.x, faceSize: 34, width: proxy.size.width)
                    TrailPin(
                        light: light, faceSize: 34, mine: true, sunOnRight: point.x < proxy.size.width * 0.8,
                        lean: point.x - across
                    ) { marker }
                    .position(TrailPin<Marker>.middle(tip: CGPoint(x: across, y: point.y - 3), faceSize: 34))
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
