import SwiftUI

/// One week as seven pins, a plate on each for every lift: solid for the days
/// done, faint for the ones to come, with an arrow for a workout on the move
/// a runner on the day of a run, and what changes in words in the sky.
public struct WeekStacks: View {
    /// One day of the week.
    public struct Peg: Equatable, Sendable {
        let letter: String
        let lifts: Int
        let isSolid: Bool
        let isToday: Bool
        /// A word over the stack: "Legs".
        let tag: String?
        let hasRun: Bool
        /// Plates that were on top and are gone: a workout missed, or sets taken off.
        let gone: Int

        public init(
            letter: String, lifts: Int, isSolid: Bool, isToday: Bool, tag: String? = nil, hasRun: Bool = false,
            gone: Int = 0
        ) {
            self.letter = letter
            self.lifts = lifts
            self.isSolid = isSolid
            self.isToday = isToday
            self.tag = tag
            self.hasRun = hasRun
            self.gone = gone
        }

        /// The plates it stands as high as.
        var height: Int { lifts + gone }
    }

    /// A workout going from one day to another, by place in the week, or two trading days.
    public struct Move: Equatable, Sendable {
        let from: Int
        let to: Int
        let isTrade: Bool

        public init(from: Int, to: Int, isTrade: Bool = false) {
            self.from = from
            self.to = to
            self.isTrade = isTrade
        }
    }

    static let height: CGFloat = 256

    private let title: String
    private let detail: String
    private let pegs: [Peg]
    private let move: Move?
    private let light: TrailLight

    @Environment(\.dynamicTypeSize) private var typeSize

    /// - Parameters:
    ///   - title: what changes: "Upper A moves to today".
    ///   - detail: what that does to the rest: "At least a full day before Upper B".
    public init(
        _ title: String, detail: String, pegs: [Peg], move: Move? = nil, light: TrailLight = .init(at: .now)
    ) {
        self.title = title
        self.detail = detail
        self.pegs = pegs
        self.move = move
        self.light = light
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            if typeSize.isAccessibilitySize { words(title: Palette.ink, detail: Palette.ink2) }
            picture
                .overlay(alignment: .topLeading) {
                    if !typeSize.isAccessibilitySize {
                        words(title: light.ink, detail: light.ink).lineLimit(1).minimumScaleFactor(0.7)
                            .padding(Space.s4)
                    }
                }
        }
    }

    private func words(title titleInk: Color, detail detailInk: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: title).font(.topsetHeadline).foregroundStyle(titleInk)
            Text(verbatim: detail).font(.topsetFootnote.weight(.medium)).foregroundStyle(detailInk)
        }
        .accessibilityElement(children: .combine)
    }

    private var picture: some View {
        GeometryReader { proxy in
            let shape = Self.shape(of: pegs, in: proxy.size)
            ZStack(alignment: .topLeading) {
                StackPicture(
                    painter: StackPainter(
                        shape: shape, done: pegs.map(\.lifts), easy: [], isAhead: false,
                        ahead: Set(pegs.indices.filter { !pegs[$0].isSolid }.map { $0 + 1 }), hasWords: true,
                        gone: Dictionary(uniqueKeysWithValues: pegs.indices.map { ($0 + 1, pegs[$0].gone) }),
                        hasLabels: true, light: light, before: pegs.map(\.lifts),
                        carry: move.map { StackCarry(from: $0.from + 1, to: $0.to + 1, isTrade: $0.isTrade) })
                ) { context in
                    if let move {
                        // Clear of the words over the stacks.
                        let lift: CGFloat = pegs.contains { $0.tag != nil } ? 18 : 0
                        var raised = context
                        raised.translateBy(x: 0, y: -lift)
                        Self.arrow(move, shape: shape, ink: light.ink, in: raised)
                    }
                }
                names(on: shape)
                    .inFixedShape()
            }
        }
        .frame(height: Self.height)
        .clipShape(.rect(cornerRadius: Radius.xl))
        // Its words say the same.
        .accessibilityHidden(true)
    }

    /// Shorter stacks where a runner stands on one, so the runner stays under the words at the top.
    static func shape(of pegs: [Peg], in size: CGSize) -> StackShape {
        StackShape(
            size: size, weeks: pegs.count, planned: max(pegs.map(\.height).max() ?? 1, 1),
            share: pegs.contains { $0.hasRun && $0.height > 0 } ? 0.31 : 0.38)
    }

    /// Each day's letter, and over its stack its workout and the run.
    private func names(on shape: StackShape) -> some View {
        ForEach(Array(pegs.enumerated()), id: \.offset) { index, peg in
            Text(verbatim: peg.letter)
                .font(.topsetFootnote.weight(peg.isToday ? .bold : .medium))
                .foregroundStyle(peg.isToday ? Color.black : .white)
                .frame(minWidth: 24, minHeight: 24)
                .background(peg.isToday ? Color.white : .clear, in: .capsule)
                .position(x: shape.across(index + 1), y: shape.size.height - 23)
            if let tag = peg.tag {
                Text(verbatim: tag)
                    .font(.topsetLabel)
                    .onSky(light)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(width: max(shape.column - 2, 0))
                    .position(x: shape.across(index + 1), y: shape.tagHeight(over: peg.height))
            }
            if peg.hasRun {
                Image(systemName: "figure.run")
                    .font(.topsetSymbolEmpty)
                    .onSky(light)
                    .position(x: shape.across(index + 1), y: shape.runnerHeight(over: peg.height))
            }
        }
    }

    /// Over the pins from the day left to the day it lands on.
    private static func arrow(_ move: Move, shape: StackShape, ink: Color, in context: GraphicsContext) {
        let start = CGPoint(x: shape.across(move.from + 1), y: shape.top - 8)
        let end = CGPoint(x: shape.across(move.to + 1), y: shape.top - 8)
        var line = Path()
        line.move(to: start)
        line.addQuadCurve(to: end, control: CGPoint(x: (start.x + end.x) / 2, y: shape.top - 48))
        head(at: end, from: start, in: &line)
        if move.isTrade { head(at: start, from: end, in: &line) }
        context.stroke(line, with: .color(ink), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
    }

    /// The arrow's point, its longer side back toward where it came from.
    private static func head(at point: CGPoint, from other: CGPoint, in line: inout Path) {
        let back: CGFloat = other.x <= point.x ? -1 : 1
        line.move(to: CGPoint(x: point.x + back * 9, y: point.y - 7))
        line.addLine(to: point)
        line.addLine(to: CGPoint(x: point.x - back * 2, y: point.y - 12))
    }
}

#Preview("A missed workout") {
    WeekStacks(
        "Upper A moves to today", detail: "At least a full day before Upper B",
        pegs: [5, 0, 5, 4, 5, 0, 0].enumerated().map { index, lifts in
            .init(
                letter: "MTWTFSS".map(String.init)[index], lifts: lifts, isSolid: index < 3, isToday: index == 2,
                tag: ["Lower", nil, "Upper", "Lower", "Upper", nil, nil][index], gone: index == 1 ? 5 : 0)
        }, move: .init(from: 1, to: 2), light: .day)
}

#Preview("After a long run") {
    WeekStacks(
        "Lower A moves to Tuesday", detail: "Upper A takes Monday",
        pegs: [0, 4, 4, 0, 4, 4, 0].enumerated().map { index, lifts in
            .init(
                letter: "SMTWTFS".map(String.init)[index], lifts: lifts, isSolid: index == 1 || index == 2,
                isToday: index == 0, tag: [nil, "Upper", "Legs", nil, "Legs", "Upper", nil][index], hasRun: index == 0)
        }, move: .init(from: 1, to: 2, isTrade: true), light: .day)
}
