import SwiftUI

/// What a lift gained on each number of sets a week, as stacks of plates: the
/// taller the stack, the more it gained. The best stands solid and the others
/// faint, each with its gain over it and its sets and months at the foot.
public struct GainStacks: View {
    /// One stretch of weeks on one number of sets.
    public struct Stack: Hashable, Sendable {
        /// Pounds a month; below zero, the lift went down.
        let gain: Double
        let gainText: String
        let sets: String
        let when: String
        let isBest: Bool

        public init(gain: Double, gainText: String, sets: String, when: String, isBest: Bool) {
            self.gain = gain
            self.gainText = gainText
            self.sets = sets
            self.when = when
            self.isBest = isBest
        }
    }

    private let stacks: [Stack]
    private let light: TrailLight

    public nonisolated static let height: CGFloat = 240
    /// A pin's most plates; a bigger gain than this many pounds shares them out.
    nonisolated static let most = 8

    public init(_ stacks: [Stack], light: TrailLight = .init(at: .now)) {
        self.stacks = stacks
        self.light = light
    }

    /// A plate for each pound, scaled down together when the best has more than a pin holds.
    nonisolated static func plates(_ gains: [Double]) -> [Int] {
        let scale = min(1, Double(most) / max(gains.max() ?? 0, 1))
        return gains.map { max(0, Int(($0 * scale).rounded())) }
    }

    public var body: some View {
        let plates = Self.plates(stacks.map(\.gain))
        GeometryReader { proxy in
            let shape = StackShape(size: proxy.size, weeks: stacks.count, planned: max(plates.max() ?? 1, 1))
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    StackPainter(
                        shape: shape, done: plates, easy: [], isAhead: false, ahead: faint, hasLabels: true,
                        light: light
                    )
                    .paint(in: context)
                }
                ForEach(Array(stacks.enumerated()), id: \.offset) { index, stack in
                    Text(verbatim: stack.gainText).font(.topsetTitle3).monospacedDigit().onSky(light)
                        .position(x: shape.across(index + 1), y: shape.top - 16)
                    VStack(spacing: 0) {
                        Text(verbatim: stack.sets).font(.topsetFootnote.weight(.semibold))
                        Text(verbatim: stack.when).font(.topsetFootnote)
                    }
                    .foregroundStyle(.white)
                    .position(x: shape.across(index + 1), y: proxy.size.height - 22)
                }
                .inFixedShape()
            }
        }
        .frame(height: Self.height)
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken))
    }

    /// The weeks that did less, counted from 1.
    private var faint: Set<Int> {
        Set(stacks.indices.filter { !stacks[$0].isBest }.map { $0 + 1 })
    }

    private var spoken: String {
        stacks.map { String(localized: "\($0.sets), \($0.when): \($0.gainText) a month") }.formatted(.list(type: .and))
    }
}

#Preview {
    GainStacks(
        [
            .init(gain: 2, gainText: "+2", sets: "8 sets", when: "Jul – Aug", isBest: false),
            .init(gain: 6, gainText: "+6", sets: "12 sets", when: "Sep – Oct", isBest: true),
            .init(gain: 3, gainText: "+3", sets: "16 sets", when: "Nov – Dec", isBest: false),
        ], light: .day)
}
