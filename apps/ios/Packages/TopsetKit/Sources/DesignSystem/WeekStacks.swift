import SwiftUI

/// One week as seven pins, a plate on each for every lift: solid for the days
/// done, faint for the ones to come, with an arrow for a workout on the move.
public struct WeekStacks: View {
    /// One day of the week.
    public struct Peg: Equatable, Sendable {
        let letter: String
        let lifts: Int
        let isSolid: Bool
        let isToday: Bool

        public init(letter: String, lifts: Int, isSolid: Bool, isToday: Bool) {
            self.letter = letter
            self.lifts = lifts
            self.isSolid = isSolid
            self.isToday = isToday
        }
    }

    /// A workout going from one day to another, by place in the week.
    public struct Move: Equatable, Sendable {
        let from: Int
        let to: Int

        public init(from: Int, to: Int) {
            self.from = from
            self.to = to
        }
    }

    static let height: CGFloat = 206

    private let pegs: [Peg]
    private let move: Move?
    private let light: TrailLight

    public init(_ pegs: [Peg], move: Move? = nil, light: TrailLight = .init(at: .now)) {
        self.pegs = pegs
        self.move = move
        self.light = light
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = StackShape(size: proxy.size, weeks: pegs.count, planned: max(pegs.map(\.lifts).max() ?? 1, 1))
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    StackPainter(
                        shape: shape, done: pegs.map(\.lifts), easy: [], isAhead: false,
                        ahead: Set(pegs.indices.filter { !pegs[$0].isSolid }.map { $0 + 1 }), light: light
                    )
                    .paint(in: context)
                    if let move { Self.arrow(move, shape: shape, ink: light.ink, in: context) }
                }
                ForEach(Array(pegs.enumerated()), id: \.offset) { index, peg in
                    Text(verbatim: peg.letter)
                        .font(.topsetFootnote.weight(peg.isToday ? .bold : .medium))
                        .foregroundStyle(peg.isToday ? Color.black : .white)
                        .frame(minWidth: 24, minHeight: 24)
                        .background(peg.isToday ? Color.white : .clear, in: .capsule)
                        .position(x: shape.across(index + 1), y: proxy.size.height - 23)
                }
                .inFixedShape()
            }
        }
        .frame(height: Self.height)
        .clipped()
        // The choices under it say the same in words.
        .accessibilityHidden(true)
    }

    /// Over the pins from the day left to the day it lands on.
    private static func arrow(_ move: Move, shape: StackShape, ink: Color, in context: GraphicsContext) {
        let start = CGPoint(x: shape.across(move.from + 1), y: shape.top - 8)
        let end = CGPoint(x: shape.across(move.to + 1), y: shape.top - 8)
        var line = Path()
        line.move(to: start)
        line.addQuadCurve(to: end, control: CGPoint(x: (start.x + end.x) / 2, y: shape.top - 48))
        line.move(to: CGPoint(x: end.x - 9, y: end.y - 7))
        line.addLine(to: end)
        line.addLine(to: CGPoint(x: end.x + 2, y: end.y - 12))
        context.stroke(line, with: .color(ink), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
    }
}

#Preview {
    WeekStacks(
        [5, 0, 5, 4, 5, 0, 0].enumerated().map { index, lifts in
            .init(letter: "MTWTFSS".map(String.init)[index], lifts: lifts, isSolid: index < 3, isToday: index == 2)
        }, move: .init(from: 1, to: 2), light: .day)
}
