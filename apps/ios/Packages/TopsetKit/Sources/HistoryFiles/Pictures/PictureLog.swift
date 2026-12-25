import Foundation

/// Workouts read from screenshots of another app, or a photo of a notebook,
/// for the lifter to check before they go in: a picture can be misread.
public struct PictureLog: Sendable, Hashable {
    public struct LoggedSet: Sendable, Hashable, Identifiable {
        public let id = UUID()
        public var loadLb: Double?
        public var reps: Int
        public var rpe: Double?
        public var isWarmup = false
        /// The letters were faint, or the numbers don't fit the sets around them.
        public var isUnsure = false

        public init(loadLb: Double?, reps: Int, rpe: Double? = nil, isWarmup: Bool = false) {
            self.loadLb = loadLb
            self.reps = reps
            self.rpe = rpe
            self.isWarmup = isWarmup
        }
    }

    public struct Lift: Sendable, Hashable, Identifiable {
        public let id = UUID()
        public var name: String
        public var sets: [LoggedSet]

        public init(name: String, sets: [LoggedSet]) {
            self.name = name
            self.sets = sets
        }

        public var isUnsure: Bool { sets.contains(where: \.isUnsure) }
    }

    public struct Workout: Sendable, Hashable, Identifiable {
        public let id = UUID()
        public var name: String?
        /// Nil when no picture of it shows a day.
        public var day: Date?
        public var lifts: [Lift]
    }

    public var workouts: [Workout]

    public init(workouts: [Workout] = []) {
        self.workouts = workouts
    }

    /// The day a workout goes in under when none of its pictures shows one: the lifter's to change.
    public static func fallbackDay(now: Date = .now, calendar: Calendar = .current) -> Date {
        noon(now, calendar)
    }

    /// Noon, so the workout stays on its own day in every nearby time zone.
    static func noon(_ date: Date, _ calendar: Calendar) -> Date {
        calendar.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
    }

    /// How many sets to look at again.
    public var unsureSets: Int { workouts.flatMap(\.lifts).flatMap(\.sets).count(where: \.isUnsure) }

    /// The log as a file like any other, once the lifter has checked it. Lifts left with no sets stay out.
    public func historyFile(calendar: Calendar = .current, now: Date = .now) -> HistoryFile {
        let read = workouts.map { workout in
            HistoryFile.Workout(
                name: workout.name ?? "Workout",
                startedAt: Self.noon(workout.day ?? now, calendar), endedAt: nil, note: nil,
                exercises: workout.lifts.filter { !$0.sets.isEmpty }.map { lift in
                    HistoryFile.Exercise(
                        name: lift.name, exerciseID: nil,
                        sets: lift.sets.map {
                            HistoryFile.LoggedSet(isWarmup: $0.isWarmup, loadLb: $0.loadLb, reps: $0.reps, rpe: $0.rpe)
                        }, superset: nil)
                })
        }
        return HistoryFile(
            source: .pictures, workouts: read.filter { !$0.exercises.isEmpty }.sorted { $0.startedAt < $1.startedAt },
            skippedRows: 0, unit: .pounds)
    }
}
