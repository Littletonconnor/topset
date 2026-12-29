import SwiftUI

/// A block of training as stacks of plates: a loading pin for each week, and
/// a plate on it for every workout finished. A short stack is a week with a
/// workout missed; an easy week's plates are smaller. Before the block starts,
/// the plates to come show faintly on their pins. Words go over the sky.
///
/// With `selected`, each week is a button that shows that week. Without it the
/// stacks are one picture that says where the lifter is.
public struct BlockStacks: View {
    private let done: [Int]
    private let planned: Int
    private let easy: Set<Int>
    private let current: Int?
    private let light: TrailLight
    private let selected: Binding<Int>?
    private let share: CGFloat
    private let isSmall: Bool
    private let phases: [StackPhase]
    /// The plates on each stack before the last change, how many changes there have been, and how many have played.
    @State private var before: [Int] = []
    @State private var changes = 1
    @State private var played = 0.0
    @Environment(\.isSettled) private var isSettled

    /// - Parameters:
    ///   - done: the workouts finished in each week, one number a week.
    ///   - planned: the workouts a week asks for.
    ///   - easy: the deload weeks, counting from 1.
    ///   - current: the week now, or nil before the first or once stopped.
    ///   - share: how much of the height a full stack may take, under two lines of words.
    ///   - isSmall: a tile, with no week numbers.
    ///   - phases: a program's phases, whose weeks `done` holds one after another; empty for a program with one.
    public init(
        done: [Int], planned: Int, easy: Set<Int>, current: Int?, light: TrailLight, selected: Binding<Int>? = nil,
        share: CGFloat = 0.38, isSmall: Bool = false, phases: [StackPhase] = []
    ) {
        self.done = done.isEmpty ? [0] : done
        self.planned = max(planned, 1)
        self.easy = easy
        self.current = current
        self.light = light
        self.selected = selected
        self.share = share
        self.isSmall = isSmall
        self.phases = phases
    }

    /// Nothing lifted and no week running: the whole block is still to come.
    private var isAhead: Bool { current == nil && done.allSatisfy { $0 == 0 } }

    public var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                let shape = StackShape(
                    size: proxy.size, weeks: done.count, planned: planned, share: share,
                    foot: isSmall ? 10 : phases.isEmpty ? 46 : 62, phases: phases.map(\.weeks))
                LandingStacks(
                    painter: StackPainter(
                        shape: shape, done: done,
                        easy: easy, isAhead: isAhead, light: light, before: before),
                    landing: isSettled || isSmall ? 1 : played - Double(changes) + 1
                )
                .accessibilityHidden(true)
                if !isSmall, !phases.isEmpty {
                    PhaseWeeks(phases: phases, column: shape.column, week: selected ?? .constant(current ?? 0)) {
                        spoken(phase: $0, week: $1)
                    }
                    .allowsHitTesting(selected != nil)
                    .accessibilityHidden(selected == nil)
                } else if !isSmall {
                    HStack(spacing: 0) {
                        ForEach(1...done.count, id: \.self) { week in number(week, in: shape) }
                    }
                    .padding(.horizontal, StackShape.margin)
                }
            }
        }
        .clipped()
        .cue(.selection, trigger: selected?.wrappedValue)
        .onAppear {
            guard played == 0 else { return }
            Motion.animate(.weight) { played = Double(changes) }
        }
        .onChange(of: done) { old, _ in
            before = old
            changes += 1
            Motion.animate(.weight) { played = Double(changes) }
        }
    }

    @ViewBuilder
    private func number(_ week: Int, in shape: StackShape) -> some View {
        if let selected {
            Button {
                selected.wrappedValue = week
            } label: {
                label(week, shown: selected.wrappedValue, in: shape)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: spoken(week)))
            .accessibilityAddTraits(week == selected.wrappedValue ? .isSelected : [])
        } else {
            label(week, shown: current, in: shape).accessibilityHidden(true)
        }
    }

    /// The number at the foot of its week, where the numbers beside it leave room. The whole column takes the tap, and
    /// a number wider than its column never pushes the others along.
    private func label(_ week: Int, shown: Int?, in shape: StackShape) -> some View {
        let isOn = week == shown
        return Color.clear
            .overlay(alignment: .bottom) {
                Text(verbatim: "\(week)")
                    .font(.topsetFootnote.weight(isOn ? .bold : .medium))
                    .monospacedDigit()
                    .foregroundStyle(isOn ? Color.black : .white)
                    .fixedSize()
                    .frame(minWidth: StackShape.number, minHeight: StackShape.number)
                    .background(isOn ? Color.white : .clear, in: .capsule)
                    .inFixedShape()
                    .padding(.bottom, Space.s2)
                    .opacity(shape.numbers(week, beside: shown) ? 1 : 0)
            }
            .contentShape(.rect)
    }

    /// "Week 3, this week, 2 of 5 workouts done".
    private func spoken(_ week: Int) -> String {
        let deload = easy.contains(week) ? ", deload" : ""
        let now = week == current ? ", this week" : ""
        guard !isAhead, current.map({ week <= $0 }) ?? true else { return "Week \(week)\(deload)" }
        return "Week \(week)\(now)\(deload), \(done[week - 1]) of \(planned) workouts done"
    }
}

extension BlockStacks {
    /// "Heavier, week 2, 1 of 4 workouts done": a phase's own week, `week` counting through all of them.
    fileprivate func spoken(phase: StackPhase, week: Int) -> String {
        let place = String(localized: "\(phase.name), week \(week - phase.before)")
        guard let current, week <= current else { return place }
        return String(localized: "\(place), \(done[week - 1]) of \(phase.planned) workouts done")
    }
}

/// The stacks with their newest plates part of the way down.
private struct LandingStacks: View, Animatable {
    let painter: StackPainter
    var landing: Double

    var animatableData: Double {
        get { landing }
        set { landing = newValue }
    }

    var body: some View {
        var now = painter
        now.landing = landing
        return Canvas { context, _ in now.paint(in: context) }
    }
}

#Preview {
    @Previewable @State var week = 3
    VStack(spacing: Space.s4) {
        BlockStacks(
            done: [5, 4, 2, 0, 0, 0, 0, 0], planned: 5, easy: [4, 8], current: 3, light: .day, selected: $week
        )
        .frame(height: 224)
        BlockStacks(
            done: Array(repeating: 0, count: 12), planned: 3, easy: [6, 12], current: nil, light: .dusk
        )
        .frame(height: 224)
        BlockStacks(done: [4, 4, 4, 4], planned: 4, easy: [], current: nil, light: .night).frame(height: 224)
    }
}
