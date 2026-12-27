import Foundation

/// What the widgets show, written by the app whenever training changes and
/// read by the widget extension, which never opens the database. Small on
/// purpose: a few hundred bytes to a few kilobytes of JSON.
public nonisolated struct WidgetSnapshot: Codable, Hashable, Sendable {
    /// The next planned session: today's, or the next day with one.
    public nonisolated struct Session: Codable, Hashable, Sendable {
        public nonisolated struct Exercise: Codable, Hashable, Sendable {
            public var id: String
            public var name: String
            /// "3 × 6–8".
            public var target: String
            /// "185 lb", when a load is set.
            public var load: String?

            public init(id: String, name: String, target: String, load: String?) {
                self.id = id
                self.name = name
                self.target = target
                self.load = load
            }
        }

        public var name: String
        /// The local day it falls on, "2026-12-11".
        public var localDate: String
        /// "5 exercises · 15 sets".
        public var detail: String
        /// "Week 3 of 8", inside a program.
        public var week: String?
        public var exercises: [Exercise]
        /// About how long it takes, from the plan's sets and rests.
        public var minutes: Int?

        public init(
            name: String, localDate: String, detail: String, week: String?, exercises: [Exercise], minutes: Int? = nil
        ) {
            self.name = name
            self.localDate = localDate
            self.detail = detail
            self.week = week
            self.exercises = exercises
            self.minutes = minutes
        }
    }

    /// This calendar week, from the calendar's first weekday.
    public nonisolated struct Week: Codable, Hashable, Sendable {
        /// The days with a lifting workout.
        public var done: Int
        /// The program's days this week; nil without a program.
        public var target: Int?
        /// One flag per day of the week, in order: trained or not.
        public var trained: [Bool]
        /// One flag per day: the program has a workout that day.
        public var planned: [Bool]
        /// The first day of the week, so a widget can mark today.
        public var start: Date?
        /// "Deadlift today", "Upper on Friday": the next planned workout.
        public var next: String?
        /// Each day lifted by its last workout's name, oldest first: the plates on the week's bar.
        public var plates: [String]?

        public init(
            done: Int, target: Int?, trained: [Bool], planned: [Bool] = [], start: Date? = nil, next: String? = nil,
            plates: [String]? = nil
        ) {
            self.done = done
            self.target = target
            self.trained = trained
            self.planned = planned
            self.start = start
            self.next = next
            self.plates = plates
        }

        /// The week as it is at `date`: an empty bar once its seven days are over, until the app writes the new one.
        public func current(at date: Date, calendar: Calendar = .current) -> Week {
            guard let start, let end = calendar.date(byAdding: .day, value: 7, to: start), date >= end else {
                return self
            }
            let off = Array(repeating: false, count: 7)
            return Week(done: 0, target: target, trained: off, planned: planned, start: end)
        }
    }

    /// One lift's estimated one-rep max and its recent history.
    public nonisolated struct Lift: Codable, Hashable, Sendable, Identifiable {
        public var id: String
        public var name: String
        /// A short name for small widgets: "Bench".
        public var shortName: String
        public var e1rmLb: Double
        /// The change over the history's span, in pounds.
        public var changeLb: Double?
        /// Best e1RM per workout over six months, oldest first.
        public var history: [Double]
        /// The top set of the last workout with the lift, "225 × 6 @ 8".
        public var last: String?
        /// The set behind the best estimate, "235 × 4".
        public var best: String?
        /// "kg" when the lifter reads kilograms; nil or "lb" for pounds. The
        /// numbers above stay pounds.
        public var unit: String?
        /// The plates on each side for the best set, as stamped; nil for a lift without a bar to draw.
        public var plates: [Double]?

        public init(
            id: String, name: String, shortName: String, e1rmLb: Double, changeLb: Double?, history: [Double],
            last: String? = nil, best: String? = nil, unit: String? = nil, plates: [Double]? = nil
        ) {
            self.id = id
            self.name = name
            self.shortName = shortName
            self.e1rmLb = e1rmLb
            self.changeLb = changeLb
            self.history = history
            self.last = last
            self.best = best
            self.unit = unit
            self.plates = plates
        }

        /// A pound value in the lifter's unit.
        public func shown(_ pounds: Double) -> Double {
            unit == "kg" ? pounds * 0.453_592_37 : pounds
        }

        /// The plates are kilograms.
        public var isMetric: Bool { unit == "kg" }

        /// "lb" or "kg".
        public var unitSymbol: String { unit == "kg" ? "kg" : "lb" }
    }

    public var writtenAt: Date
    public var next: Session?
    /// The sessions after it for two weeks, by date, so a widget can move on without the app.
    public var later: [Session]?
    public var week: Week
    /// Most-trained first; the One lift widget starts on the first.
    public var lifts: [Lift]
    /// The workout running now, so Next workout can offer Resume.
    public var running: Running?
    /// The day's finished workout, so Next workout can say it's done.
    public var doneToday: Done?
    /// The program's name once its last week has passed, or will have by `finishedOn`.
    public var finishedProgram: String?
    /// The local day from which the program is over; nil when it already was.
    public var finishedOn: String?

    public var workoutRunning: Bool { running != nil }

    public init(
        writtenAt: Date, next: Session?, later: [Session]? = nil, week: Week, lifts: [Lift],
        running: Running? = nil, doneToday: Done? = nil, finishedProgram: String? = nil, finishedOn: String? = nil
    ) {
        self.writtenAt = writtenAt
        self.next = next
        self.later = later
        self.week = week
        self.lifts = lifts
        self.running = running
        self.doneToday = doneToday
        self.finishedProgram = finishedProgram
        self.finishedOn = finishedOn
    }

    /// The session to show on a local day, "2026-12-11": that day's, or the next one after it.
    public func session(on localDate: String) -> Session? {
        ([next].compactMap(\.self) + (later ?? [])).first { $0.localDate.isEmpty || $0.localDate >= localDate }
    }

    /// What a widget shows before the app has written anything.
    public static let empty = WidgetSnapshot(
        writtenAt: .distantPast, next: nil,
        week: Week(done: 0, target: nil, trained: Array(repeating: false, count: 7)),
        lifts: [])
}
