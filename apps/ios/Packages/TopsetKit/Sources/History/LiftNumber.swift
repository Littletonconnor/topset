import Foundation
import Store
import Training

/// The number a lift's page leads with, without the rest of its chart: the weight lifted lately (or its
/// help, reps, time or distance), and where it was before. The list of lifts shows the same one.
/// The server reads a friend's the same way (`friendWeight.ts`): change both together.
nonisolated struct LiftNumber: Hashable, Sendable {
    let measure: LiftDots.Measure
    /// Every workout the number is read from, oldest first, far lighter ones left out.
    let line: [LiftDots.Dot]
    /// Nil with no workout to read it from.
    let now: Double?

    /// - Parameter bodyweight: a lift done with body weight, whose weight is what was added.
    init(_ history: ExerciseHistory, bodyweight: Bool) {
        let measure = LiftDots.measure(history, bodyweight: bodyweight)
        let light = history.lightIDs
        let all = history.sessions.reversed().compactMap { session in
            LiftDots.value(session, measure, best: history.best).map { value in
                LiftDots.Dot(
                    id: session.id, date: session.date, value: value, sets: "", isLight: light.contains(session.id))
            }
        }
        let steady = all.filter { !$0.isLight }
        self.measure = measure
        line = steady.isEmpty ? all : steady
        now = LiftDots.current(line, measure)
    }

    /// The number as it stood before a date; nil with no workout by then, or none since.
    func before(_ date: Date) -> Double? {
        let earlier = line.filter { $0.date < date }
        return earlier.count < line.count ? LiftDots.current(earlier, measure) : nil
    }
}
