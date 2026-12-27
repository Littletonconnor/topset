import Foundation
import Training

/// The number a lift's page leads with, without the rest of its chart: the weight lifted lately (or its
/// help, reps, time or distance), and where it was before. The list of lifts, History's own answer and Today show the
/// same one. The server reads a friend's the same way (`friendWeight.ts`): change both together.
public struct LiftNumber: Hashable, Sendable {
    /// One workout's, in the lifter's unit.
    public struct Point: Hashable, Sendable {
        public let date: Date
        public let value: Double

        public init(date: Date, value: Double) {
            self.date = date
            self.value = value
        }
    }

    /// Workouts the number is read from, so one lighter day never looks like lost strength.
    public static let recent = 3
    /// How many months of workouts it is read from, wherever it shows without the lift's page.
    public static let months = 6

    public let measure: LiftMeasure
    /// Every workout the number is read from, oldest first, far lighter ones left out.
    public let line: [Point]
    /// Nil with no workout to read it from.
    public let now: Double?

    /// - Parameter bodyweight: a lift done with body weight, whose weight is what was added.
    public init(_ history: ExerciseHistory, bodyweight: Bool) {
        let measure = LiftMeasure(history, bodyweight: bodyweight)
        let light = history.lightIDs
        let all = history.sessions.reversed().compactMap { session in
            measure.value(session, best: history.best).map { value in
                (point: Point(date: session.date, value: value), isLight: light.contains(session.id))
            }
        }
        let steady = all.filter { !$0.isLight }
        self.measure = measure
        line = (steady.isEmpty ? all : steady).map(\.point)
        now = Self.current(line, measure)
    }

    /// The number as it stood before a date; nil with no workout by then, or none since.
    public func before(_ date: Date) -> Double? {
        let earlier = line.filter { $0.date < date }
        return earlier.count < line.count ? Self.current(earlier, measure) : nil
    }

    /// The best of the last three workouts, none from before a break of three weeks.
    public static func current(_ points: [Point], _ measure: LiftMeasure) -> Double? {
        let back = ExerciseHistory.gaps(points.map(\.date)).last?.end ?? .distantPast
        let values = points.filter { $0.date >= back }.suffix(recent).map(\.value)
        return measure.lessIsBetter ? values.min() : values.max()
    }
}
