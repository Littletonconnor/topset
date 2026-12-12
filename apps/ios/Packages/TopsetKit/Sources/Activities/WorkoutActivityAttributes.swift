import ActivityKit
import Foundation

/// The running workout as the Lock Screen and Dynamic Island show it. The app
/// starts it when a workout opens and updates it on every write; it stays
/// small (well under ActivityKit's 4 KB) and holds only what the views draw.
public nonisolated struct WorkoutActivityAttributes: ActivityAttributes {
    public nonisolated struct ContentState: Codable, Hashable, Sendable {
        /// "Push A".
        public var name: String
        public var setsDone: Int
        public var setsTotal: Int
        /// The next set to log, such as "Bench 185 × 8"; nil when every set is done.
        public var next: String?
        /// The next set's exercise, for its drawing.
        public var nextExerciseID: String?
        /// When the rest timer reaches zero; nil when no timer runs.
        public var restEndsAt: Date?
        /// The length the running rest timer started with.
        public var restSeconds: Int

        public init(
            name: String, setsDone: Int, setsTotal: Int, next: String?, nextExerciseID: String?, restEndsAt: Date?,
            restSeconds: Int
        ) {
            self.name = name
            self.setsDone = setsDone
            self.setsTotal = setsTotal
            self.next = next
            self.nextExerciseID = nextExerciseID
            self.restEndsAt = restEndsAt
            self.restSeconds = restSeconds
        }

        /// The rest timer's span, while it runs at `now`.
        public func rest(at now: Date) -> ClosedRange<Date>? {
            guard let restEndsAt, restEndsAt > now else { return nil }
            return restEndsAt.addingTimeInterval(-TimeInterval(max(restSeconds, 1)))...restEndsAt
        }

        /// A workout with no exercises yet, such as a quick start.
        public var isEmpty: Bool { setsTotal == 0 }

        /// "4 of 15 sets".
        public var progressText: String { "\(setsDone) of \(setsTotal) sets" }
    }

    /// "ses_…": the workout this activity follows.
    public var workoutID: String
    public var startedAt: Date

    public init(workoutID: String, startedAt: Date) {
        self.workoutID = workoutID
        self.startedAt = startedAt
    }
}
