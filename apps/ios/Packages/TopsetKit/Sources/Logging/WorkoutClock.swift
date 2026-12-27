import Foundation
import Store

/// The workout's one clock off its own screen: the rest counting down, or,
/// between rests, how long the workout has run.
struct WorkoutClock: Equatable {
    let isResting: Bool
    /// The last seconds of a rest, in blue.
    let isHot: Bool
    let text: String

    init(_ workout: Workout, at now: Date) {
        self.init(startedAt: workout.startedAt, restEndsAt: workout.restEndsAt, at: now)
    }

    init(startedAt: Date, restEndsAt: Date?, at now: Date) {
        if let restEndsAt, restEndsAt > now {
            let seconds = Int(restEndsAt.timeIntervalSince(now).rounded(.up))
            isResting = true
            isHot = seconds <= RestDock.hotSeconds
            text = RestDock.clock(seconds)
        } else {
            isResting = false
            isHot = false
            text = Self.elapsed(Int(now.timeIntervalSince(startedAt)))
        }
    }

    var symbol: String { isResting ? "timer" : "figure.strengthtraining.traditional" }

    /// "42:10", then "1:02:10", the way the workout's own clock counts.
    static func elapsed(_ seconds: Int) -> String {
        let seconds = max(0, seconds)
        guard seconds >= 3600 else { return RestDock.clock(seconds) }
        let past = RestDock.clock(seconds % 3600)
        return "\(seconds / 3600):\(past.count < 5 ? "0" : "")\(past)"
    }
}
