import SwiftUI

/// The weights of one lift over the weeks its max holds for, as stacks of
/// plates: taller for a heavier week and small plates for the easy one, each
/// with its weight over it and its week and percent at the foot.
public struct PercentWeeks: View {
    public struct Week: Hashable, Sendable {
        let number: Int
        let percent: String
        let weight: String
        /// What sets its height against the others, in pounds.
        let load: Double
        let isLighter: Bool

        public init(number: Int, percent: String, weight: String, load: Double, isLighter: Bool) {
            self.number = number
            self.percent = percent
            self.weight = weight
            self.load = load
            self.isLighter = isLighter
        }
    }

    private let lift: String
    private let weeks: [Week]
    private let light: TrailLight

    public nonisolated static let height: CGFloat = 256
    /// Plates on the lightest week's pin and the heaviest's.
    nonisolated static let plates = (fewest: 2, most: 6)

    /// - Parameter lift: whose weights they are, over the sky.
    public init(_ lift: String, weeks: [Week], light: TrailLight = .init(at: .now)) {
        self.lift = lift
        self.weeks = weeks
        self.light = light
    }

    /// Weeks that differ by a few plates in all, spread so each step shows.
    nonisolated static func plates(_ loads: [Double]) -> [Int] {
        guard let low = loads.min(), let high = loads.max(), high > low else { return loads.map { _ in plates.most } }
        return loads.map { load in
            plates.fewest + Int((Double(plates.most - plates.fewest) * (load - low) / (high - low)).rounded())
        }
    }

    public var body: some View {
        let plates = Self.plates(weeks.map(\.load))
        GeometryReader { proxy in
            let shape = StackShape(size: proxy.size, weeks: weeks.count, planned: Self.plates.most)
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    StackPainter(shape: shape, done: plates, easy: easy, isAhead: false, light: light)
                        .paint(in: context)
                }
                Text(verbatim: lift).font(.topsetHeadline).foregroundStyle(light.ink)
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .padding(Space.s4)
                ForEach(Array(weeks.enumerated()), id: \.offset) { index, week in
                    Text(verbatim: week.weight).font(.topsetTitle3).monospacedDigit().foregroundStyle(light.ink)
                        .position(x: shape.across(index + 1), y: shape.top - 16)
                    VStack(spacing: 0) {
                        Text("Week \(week.number)").font(.topsetFootnote.weight(.semibold))
                        Text(verbatim: week.percent).font(.topsetFootnote).monospacedDigit()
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

    /// The easy weeks' places, counted from 1.
    private var easy: Set<Int> { Set(weeks.indices.filter { weeks[$0].isLighter }.map { $0 + 1 }) }

    private var spoken: String {
        let each = weeks.map { String(localized: "week \($0.number), \($0.weight), \($0.percent)") }
        return "\(lift): \(each.formatted(.list(type: .and)))"
    }
}

#Preview {
    PercentWeeks(
        "Back Squat",
        weeks: [
            .init(number: 1, percent: "75%", weight: "235", load: 235, isLighter: false),
            .init(number: 2, percent: "80%", weight: "250", load: 250, isLighter: false),
            .init(number: 3, percent: "85%", weight: "265", load: 265, isLighter: false),
            .init(number: 4, percent: "65%", weight: "200", load: 200, isLighter: true),
        ], light: .day)
}
