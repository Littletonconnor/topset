import SwiftUI

/// One lift on its first day beside the same lift now, as two stacks of
/// plates: what was added stands in gold on top, with each figure over its
/// stack and its day at the foot.
public struct ThenNowStacks: View {
    /// One of the two.
    public struct Stack: Hashable, Sendable {
        /// Its weight in the lifter's unit, or its reps.
        let value: Double
        let text: String
        let day: String

        public init(value: Double, text: String, day: String) {
            self.value = value
            self.text = text
            self.day = day
        }
    }

    private let then: Stack
    private let now: Stack
    private let light: TrailLight

    public nonisolated static let height: CGFloat = 240
    /// A pin's most plates.
    nonisolated static let most = 10.0
    /// What one plate can stand for, so the count stays easy to read.
    nonisolated private static let steps: [Double] = [1, 2.5, 5, 10, 20, 25, 50, 100, 200]

    public init(then: Stack, now: Stack, light: TrailLight = .init(at: .now)) {
        self.then = then
        self.now = now
        self.light = light
    }

    /// The plates on each pin, in step with the two figures. A gain too small
    /// for a plate of its own still gets one.
    nonisolated static func plates(_ then: Double, _ now: Double) -> (then: Int, now: Int) {
        let top = max(then, now)
        let step = steps.first { top / $0 <= most } ?? top / most
        var counts = [then, now].map { max(1, Int(($0 / step).rounded())) }
        if then != now, counts[0] == counts[1] { counts[now > then ? 1 : 0] += 1 }
        return (counts[0], counts[1])
    }

    public var body: some View {
        let plates = Self.plates(then.value, now.value)
        let counts = [plates.then, plates.now]
        GeometryReader { proxy in
            let shape = StackShape(size: proxy.size, weeks: 2, planned: max(plates.then, plates.now))
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    StackPainter(
                        shape: shape, done: counts, easy: [], isAhead: false,
                        added: [2: max(0, plates.now - plates.then)], hasLabels: true, light: light
                    )
                    .paint(in: context)
                }
                ForEach(Array([then, now].enumerated()), id: \.offset) { index, stack in
                    Text(verbatim: stack.text).font(.topsetTitle3).monospacedDigit().onSky(light)
                        .position(x: shape.across(index + 1), y: shape.top - 16)
                    Text(verbatim: stack.day).font(.topsetFootnote.weight(.semibold)).foregroundStyle(.white)
                        .position(x: shape.across(index + 1), y: proxy.size.height - 23)
                }
                .inFixedShape()
            }
        }
        .frame(height: Self.height)
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(then.day): \(then.text). \(now.day): \(now.text)."))
    }
}

#Preview {
    VStack {
        ThenNowStacks(
            then: .init(value: 60, text: "60", day: "Day 1"), now: .init(value: 80, text: "80", day: "Now"),
            light: .day)
        ThenNowStacks(
            then: .init(value: 8, text: "8 reps", day: "Day 1"), now: .init(value: 11, text: "11 reps", day: "Now"),
            light: .night)
    }
}
