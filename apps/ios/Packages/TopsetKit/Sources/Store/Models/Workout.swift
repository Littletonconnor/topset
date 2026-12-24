import Contracts
import Foundation
import SwiftData

/// One workout: `Session` in the schema. Created when the lifter starts, and
/// written on every tap, so a workout survives the app being killed.
@Model
public final class Workout {
    public enum Status: String, Codable, Sendable {
        case inProgress = "in_progress"
        case completed
        case discarded
    }

    /// "ses_" and a ULID.
    @Attribute(.unique) public var id: String
    /// The day's name, or "Workout" when ad hoc.
    public var name: String
    var statusRaw: String
    /// "2026-12-11" in `timeZone`, so Monday's workout stays Monday after travel.
    public var localDate: String
    public var timeZone: String
    public var startedAt: Date
    public var endedAt: Date?
    public var note: String?
    /// When the running rest timer reaches zero; nil when no timer runs.
    public var restEndsAt: Date?
    /// The length the running rest timer started with, for its progress bar.
    public var restTotalSeconds: Int
    /// Bumped on every write. Sync sends it so the server keeps the newest.
    public var rev: Int
    public var createdAt: Date
    public var updatedAt: Date
    /// The workout's id in Apple Health once it has been written there, so it
    /// is written once.
    public var healthWorkoutID: String?
    /// The app that recorded a run brought in from Apple Health ("Strava",
    /// "Workout"); nil for every workout logged in Topset.
    public var healthSource: String?
    /// The `ImportBatch` this workout came in with; nil for workouts logged here.
    public var importID: String?
    /// The program this workout is a day of, and that day's key; nil for a
    /// workout started without a program. Changes made mid-workout "from now
    /// on" and Ask your AI read these.
    public var programID: String?
    public var dayKey: String?
    /// The program slots whose every logged working set met their target
    /// (the bottom of the reps, no harder than the top RPE), and those that
    /// didn't, judged as the workout finished. A ramping program reads these
    /// instead of old sets. Nil on workouts finished before they were kept.
    public var slotsMet: [String]?
    public var slotsMissed: [String]?
    /// A lighter session: a program's planned deload week, or a day the
    /// lifter or their AI made lighter for the week. Progression skips it and
    /// the next session goes back to the load lifted before it.
    public var deload: Bool = false
    @Relationship(deleteRule: .cascade, inverse: \WorkoutExercise.workout)
    public var exercises: [WorkoutExercise] = []

    public init(name: String, startedAt: Date = .now, calendar: Calendar = .current) {
        id = SessionID().rawValue
        self.name = name
        statusRaw = Status.inProgress.rawValue
        localDate = LocalDate.string(for: startedAt, calendar: calendar)
        timeZone = calendar.timeZone.identifier
        self.startedAt = startedAt
        restTotalSeconds = 0
        rev = 1
        createdAt = startedAt
        updatedAt = startedAt
    }

    public var status: Status {
        get { Status(rawValue: statusRaw) ?? .inProgress }
        set { statusRaw = newValue.rawValue }
    }

    /// `log_session` on the server puts a workout an AI logs at noon UTC on its
    /// day: it starts then, or with no length given only its sets say so.
    var isTimeAssumed: Bool {
        [startedAt, endedAt].contains { date in
            date.map { $0.timeIntervalSince1970.truncatingRemainder(dividingBy: 86_400) == 43_200 } ?? false
        }
    }

    /// The exercises in the order the lifter does them.
    public var orderedExercises: [WorkoutExercise] {
        exercises.sorted { $0.position < $1.position }
    }

    /// Marks a write: the screen and sync both read from here.
    func touch(at date: Date = .now) {
        rev += 1
        updatedAt = date
    }
}

/// Local calendar dates as the schema writes them: "2026-12-11".
public enum LocalDate {
    public static func string(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let year = parts.year ?? 1970
        let month = parts.month ?? 1
        let day = parts.day ?? 1
        return "\(year)-\(month < 10 ? "0" : "")\(month)-\(day < 10 ? "0" : "")\(day)"
    }

    /// The start of the day "2026-12-11" names, in `calendar`; nil for any other text.
    public static func date(from text: String, calendar: Calendar = .current) -> Date? {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}
