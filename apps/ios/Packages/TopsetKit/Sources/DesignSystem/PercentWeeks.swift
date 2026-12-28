import SwiftUI

/// The weights of one lift over the weeks its max holds for, as stacks of
/// plates: taller for a heavier week and small plates for the easy one, each
/// with its weight over it and its week and percent at the foot.
public struct PercentWeeks: View {
    public struct Week: Hashable, Sendable {
        /// "Week 1", "Feb 6", "Attempt 2".
        let name: String
        let percent: String?
        let weight: String
        /// What sets its height against the others, in pounds.
        let load: Double
        let isLighter: Bool
        /// The day everything builds to, under a flag.
        let isGoal: Bool

        /// A stack that isn't a week at a percent: a max day, an attempt.
        public init(name: String, weight: String, load: Double, isGoal: Bool = false) {
            self.name = name
            percent = nil
            self.weight = weight
            self.load = load
            isLighter = false
            self.isGoal = isGoal
        }

        public init(number: Int, percent: String, weight: String, load: Double, isLighter: Bool) {
            name = String(localized: "Week \(number)")
            self.percent = percent
            self.weight = weight
            self.load = load
            self.isLighter = isLighter
            isGoal = false
        }
    }

    private let lift: String
    private let weeks: [Week]
    private let ahead: Set<Int>
    private let light: TrailLight

    public nonisolated static let height: CGFloat = 256
    /// Plates on the lightest week's pin and the heaviest's.
    nonisolated static let plates = (fewest: 2, most: 6)

    /// - Parameters:
    ///   - lift: whose weights they are, over the sky.
    ///   - ahead: the stacks still to come, counted from 1, shown faintly.
    public init(_ lift: String, weeks: [Week], ahead: Set<Int> = [], light: TrailLight = .init(at: .now)) {
        self.lift = lift
        self.weeks = weeks
        self.ahead = ahead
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
                    StackPainter(
                        shape: shape, done: plates, easy: easy, isAhead: false, ahead: ahead, hasLabels: true,
                        light: light
                    )
                    .paint(in: context)
                }
                Text(verbatim: lift).font(.topsetHeadline).onSky(light)
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .padding(Space.s4)
                ForEach(Array(weeks.enumerated()), id: \.offset) { index, week in
                    Text(verbatim: week.weight).font(.topsetTitle3).monospacedDigit().onSky(light)
                        .position(x: shape.across(index + 1), y: shape.top - 16)
                    if week.isGoal {
                        Image(systemName: "flag.fill").font(.topsetHeadline).onSky(light)
                            .position(x: shape.across(index + 1), y: shape.top - 42)
                    }
                    VStack(spacing: 0) {
                        Text(verbatim: week.name).font(.topsetFootnote.weight(.semibold))
                        if let percent = week.percent {
                            Text(verbatim: percent).font(.topsetFootnote).monospacedDigit()
                        }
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
        let each = weeks.map { [$0.name, $0.weight, $0.percent].compactMap(\.self).joined(separator: ", ") }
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
