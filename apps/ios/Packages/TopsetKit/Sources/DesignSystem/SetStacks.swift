import SwiftUI

/// The workouts of an easy week and the first full one after it, as stacks of
/// plates: a plate for each set of a lift, with the count over the stack and the
/// day at its foot. Workouts still to come are faint.
public struct SetStacks: View {
    public struct Workout: Equatable, Sendable {
        let sets: Int
        let label: String
        let isSolid: Bool

        /// - Parameters:
        ///   - sets: the most sets a lift has in the workout.
        ///   - label: the day, "Today" or "Wed".
        ///   - isSolid: done, or the next one.
        public init(sets: Int, label: String, isSolid: Bool) {
            self.sets = sets
            self.label = label
            self.isSolid = isSolid
        }
    }

    private let workouts: [Workout]
    private let light: TrailLight
    /// More stacks than this leave no room for "2 sets" over each.
    static let widest = 5

    public nonisolated static let height: CGFloat = 206

    public init(_ workouts: [Workout], light: TrailLight = .init(at: .now)) {
        self.workouts = workouts
        self.light = light
    }

    public var body: some View {
        GeometryReader { proxy in
            let shape = StackShape(
                size: proxy.size, weeks: max(workouts.count, 1), planned: max(workouts.map(\.sets).max() ?? 1, 4))
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    StackPainter(
                        shape: shape, done: workouts.map(\.sets), easy: [], isAhead: false, ahead: ahead,
                        hasLabels: true, light: light
                    )
                    .paint(in: context)
                }
                ForEach(Array(workouts.enumerated()), id: \.offset) { index, workout in
                    Text(verbatim: count(workout)).font(.topsetHeadline).monospacedDigit().onSky(light)
                        .position(x: shape.across(index + 1), y: shape.top - 16)
                    Text(verbatim: workout.label).font(.topsetFootnote.weight(.semibold)).foregroundStyle(.white)
                        .position(x: shape.across(index + 1), y: proxy.size.height - 23)
                }
                .inFixedShape()
            }
        }
        .frame(height: Self.height)
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: spoken))
    }

    /// The stacks still to come, counted from 1.
    var ahead: Set<Int> {
        Set(workouts.indices.filter { !workouts[$0].isSolid }.map { $0 + 1 })
    }

    func count(_ workout: Workout) -> String {
        if workouts.count > Self.widest { return "\(workout.sets)" }
        return workout.sets == 1 ? String(localized: "1 set") : String(localized: "\(workout.sets) sets")
    }

    /// "Today, 2 sets of each lift. Mon, 3 sets of each lift."
    private var spoken: String {
        workouts.map { String(localized: "\($0.label), up to \($0.sets) sets of each lift.") }.joined(separator: " ")
    }
}

#Preview {
    SetStacks(
        [
            .init(sets: 2, label: "Today", isSolid: true), .init(sets: 2, label: "Wed", isSolid: false),
            .init(sets: 2, label: "Fri", isSolid: false), .init(sets: 3, label: "Jan 4", isSolid: false),
        ], light: .day)
}
