import ActivityKit
import Foundation

/// The run, class or other cardio being tracked, as the Lock Screen and Dynamic Island show
/// it. The clock is drawn by the system from `clockStart`, so it ticks between
/// updates; the figures arrive as text, already in the lifter's unit.
public nonisolated struct RunActivityAttributes: ActivityAttributes, Sendable {
    public nonisolated struct ContentState: Codable, Hashable, Sendable {
        /// Where the clock counts up from, with every pause already taken out.
        public var clockStart: Date
        /// The time it stopped at, "24:10"; nil while it runs.
        public var pausedAt: String?
        /// "2.41"; nil for a class or a machine, which has only its time.
        public var distance: String?
        /// "mi" or "km".
        public var unit: String
        /// "8:52"; nil until there is ground enough to say.
        public var pace: String?
        /// The heart rate now; nil when nothing sends one.
        public var bpm: Int?

        public init(
            clockStart: Date, pausedAt: String?, distance: String?, unit: String, pace: String?, bpm: Int?
        ) {
            self.clockStart = clockStart
            self.pausedAt = pausedAt
            self.distance = distance
            self.unit = unit
            self.pace = pace
            self.bpm = bpm
        }

        public var isPaused: Bool { pausedAt != nil }

        /// What the running clock counts through; longer than an activity can last.
        public var clock: ClosedRange<Date> { clockStart...clockStart.addingTimeInterval(86_400) }

        /// With no update for this long the figures are old: Topset was closed or is asleep.
        public static let freshFor: TimeInterval = 180

        /// When the system should redraw it as out of date. Paused figures don't age.
        public func staleDate(at now: Date) -> Date? { isPaused ? nil : now.addingTimeInterval(Self.freshFor) }
    }

    public var startedAt: Date
    public var walking: Bool
    public var treadmill: Bool
    /// The catalog exercise it is logged as, for its picture, and its name, "Spin
    /// class". Nil on one started before every kind of cardio could be.
    public var exerciseID: String?
    public var name: String?

    public init(
        startedAt: Date, walking: Bool, treadmill: Bool, exerciseID: String? = nil, name: String? = nil
    ) {
        self.startedAt = startedAt
        self.walking = walking
        self.treadmill = treadmill
        self.exerciseID = exerciseID
        self.name = name
    }

    /// "Outdoor run".
    public var title: String {
        if let name { return name }
        return switch (walking, treadmill) {
        case (false, false): String(localized: "Outdoor run")
        case (false, true): String(localized: "Treadmill run")
        case (true, false): String(localized: "Outdoor walk")
        case (true, true): String(localized: "Treadmill walk")
        }
    }

    public var symbol: String { walking ? "figure.walk" : "figure.run" }
}
