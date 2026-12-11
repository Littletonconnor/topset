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

        public init(name: String, localDate: String, detail: String, week: String?, exercises: [Exercise]) {
            self.name = name
            self.localDate = localDate
            self.detail = detail
            self.week = week
            self.exercises = exercises
        }
    }

    /// This calendar week, from the calendar's first weekday.
    public nonisolated struct Week: Codable, Hashable, Sendable {
        public var done: Int
        /// The program's sessions this week; nil without a program.
        public var target: Int?
        public var tonnageLb: Double
        /// One flag per day of the week, in order: trained or not.
        public var trained: [Bool]

        public init(done: Int, target: Int?, tonnageLb: Double, trained: [Bool]) {
            self.done = done
            self.target = target
            self.tonnageLb = tonnageLb
            self.trained = trained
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

        public init(id: String, name: String, shortName: String, e1rmLb: Double, changeLb: Double?, history: [Double]) {
            self.id = id
            self.name = name
            self.shortName = shortName
            self.e1rmLb = e1rmLb
            self.changeLb = changeLb
            self.history = history
        }
    }

    public var writtenAt: Date
    public var next: Session?
    public var week: Week
    /// Most-trained first; the One lift widget starts on the first.
    public var lifts: [Lift]
    /// True while a workout runs, so the Today widget can say so.
    public var workoutRunning: Bool

    public init(writtenAt: Date, next: Session?, week: Week, lifts: [Lift], workoutRunning: Bool) {
        self.writtenAt = writtenAt
        self.next = next
        self.week = week
        self.lifts = lifts
        self.workoutRunning = workoutRunning
    }

    /// What a widget shows before the app has written anything.
    public static let empty = WidgetSnapshot(
        writtenAt: .distantPast, next: nil,
        week: Week(done: 0, target: nil, tonnageLb: 0, trained: Array(repeating: false, count: 7)),
        lifts: [], workoutRunning: false)
}
