import SwiftUI

/// A few workouts that each go heavier, as stacks of plates: one plate more on
/// every pin, the first solid and the rest still to come, with its weight over
/// each stack and its turn at the foot.
public struct StepStacks: View {
    private let weights: [String]
    private let light: TrailLight

    public nonisolated static let height: CGFloat = 206

    /// - Parameter weights: each workout's, lightest first.
    public init(_ weights: [String], light: TrailLight = .init(at: .now)) {
        self.weights = weights
        self.light = light
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = StackShape(size: proxy.size, weeks: weights.count, planned: weights.count)
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    StackPainter(
                        shape: shape, done: Array(1...max(weights.count, 1)), easy: [], isAhead: false,
                        ahead: Set(2...max(weights.count, 2)), hasLabels: true, light: light
                    )
                    .paint(in: context)
                }
                ForEach(Array(weights.enumerated()), id: \.offset) { index, weight in
                    Text(verbatim: weight).font(.topsetTitle3).monospacedDigit().onSky(light)
                        .position(x: shape.across(index + 1), y: shape.top - 16)
                    Text(verbatim: Self.turn(index)).font(.topsetFootnote.weight(.semibold)).foregroundStyle(.white)
                        .position(x: shape.across(index + 1), y: proxy.size.height - 23)
                }
                .inFixedShape()
            }
        }
        .frame(height: Self.height)
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Your next workouts: \(weights.joined(separator: ", "))"))
    }

    private static func turn(_ index: Int) -> String {
        index == 0 ? String(localized: "Next") : String(localized: "Workout \(index + 1)")
    }
}

#Preview {
    StepStacks(["115", "145", "175", "195"], light: .day)
}
