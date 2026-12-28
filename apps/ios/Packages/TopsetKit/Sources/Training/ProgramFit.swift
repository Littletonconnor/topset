// Ported from packages/training/src/programFit.ts and fitTypes.ts. Fixtures: fit.json.

/// Does a program fit the lifter's week? Days, time, equipment, limits, sets
/// per muscle, muscles to bring up and lifts that start new, in that order.
/// Each problem carries one fix where one exists; nothing blocks starting.
/// Every program review shows it first, whoever made the program.
public struct ProgramFit: Codable, Hashable, Sendable {
    public struct Exercise: Codable, Hashable, Sendable {
        public var id: String
        public var name: String
        public var sets: Int
        /// The catalog's movement pattern, or nil for a lift without one.
        public var movementPattern: String?
        public var primaryMuscles: [String]
        public var secondaryMuscles: [String]
        /// Equipment it needs that the gym doesn't list: ["cable"].
        public var missingEquipment: [String]
        /// The lifter took it out of their gym.
        public var isRemoved: Bool

        public init(
            id: String, name: String, sets: Int, movementPattern: String?, primaryMuscles: [String],
            secondaryMuscles: [String], missingEquipment: [String] = [],
            isRemoved: Bool = false
        ) {
            self.id = id
            self.name = name
            self.sets = sets
            self.movementPattern = movementPattern
            self.primaryMuscles = primaryMuscles
            self.secondaryMuscles = secondaryMuscles
            self.missingEquipment = missingEquipment
            self.isRemoved = isRemoved
        }

        /// The gym has what it needs, and the lifter kept it.
        var isInGym: Bool { missingEquipment.isEmpty && !isRemoved }
    }

    public struct Day: Codable, Hashable, Sendable {
        public var name: String
        /// "mon" … "sun", or nil on any days.
        public var weekday: String?
        /// About how long the day takes.
        public var minutes: Int
        public var exercises: [Exercise]

        public init(name: String, weekday: String?, minutes: Int, exercises: [Exercise]) {
            self.name = name
            self.weekday = weekday
            self.minutes = minutes
            self.exercises = exercises
        }
    }

    public struct Limit: Codable, Hashable, Sendable {
        public var area: String
        public var note: String

        public init(area: String, note: String) {
            self.area = area
            self.note = note
        }
    }

    public struct Lifter: Codable, Hashable, Sendable {
        /// The days they train; empty when they haven't said.
        public var weekdays: [String]
        /// Nil for no limit.
        public var sessionMinutes: Int?
        public var experience: Experience
        public var constraints: [Limit]

        public init(weekdays: [String], sessionMinutes: Int?, experience: Experience, constraints: [Limit] = []) {
            self.weekdays = weekdays
            self.sessionMinutes = sessionMinutes
            self.experience = experience
            self.constraints = constraints
        }
    }

    public struct Gym: Codable, Hashable, Sendable {
        public var name: String

        public init(name: String) { self.name = name }
    }

    public struct Input: Codable, Hashable, Sendable {
        public var weeks: Int
        public var goal: Goal
        /// "set_days" or "any_days".
        public var schedule: String
        public var days: [Day]
        public var lifter: Lifter
        /// Nil when no gym is set up.
        public var gym: Gym?
        public var focus: [Muscle]
        /// Lifts in the program the lifter has never logged.
        public var newLifts: Int

        public init(
            weeks: Int, goal: Goal, schedule: String, days: [Day], lifter: Lifter, gym: Gym?, focus: [Muscle] = [],
            newLifts: Int = 0
        ) {
            self.weeks = weeks
            self.goal = goal
            self.schedule = schedule
            self.days = days
            self.lifter = lifter
            self.gym = gym
            self.focus = focus
            self.newLifts = newLifts
        }
    }

    public enum Check: String, Codable, Hashable, Sendable {
        case days, time, kit, limit, volume, focus
        case newLifts = "new_lifts"
    }

    public enum Status: String, Codable, Hashable, Sendable {
        case ok, fix, note
    }

    /// One row: fix rows count toward "N things to fix".
    public struct Row: Codable, Hashable, Sendable, Identifiable {
        public var check: Check
        /// "Days", "Time", "Equipment", "Left shoulder", "Sets per muscle", "Side delts", "New lifts".
        public var title: String
        /// "About 72 min on Pull. Yours are 60."
        public var detail: String
        public var status: Status
        /// "Drop 3 sets from Pull"; nil when there is nothing to fix or no one change does it.
        public var fix: String?
        public var id: String { "\(check.rawValue) \(title)" }
    }

    public var fits: Bool
    public var toFix: Int
    /// "Fits your week" or "2 things to fix".
    public var headline: String
    public var rows: [Row]

    public init(_ input: Input) {
        var rows = [Self.daysRow(input), Self.timeRow(input)]
        if let kit = Self.kitRow(input) { rows.append(kit) }
        rows += Self.limitRows(input)
        rows.append(Self.volumeRow(input))
        rows += Self.focusRows(input)
        rows += Self.newLiftRow(input)
        let count = rows.filter { $0.status == .fix }.count
        fits = count == 0
        toFix = count
        headline = count == 0 ? "Fits your week" : "\(count) \(count == 1 ? "thing" : "things") to fix"
        self.rows = rows
    }

    static let weekdays = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
    static let weekdayNames = [
        "mon": "Monday", "tue": "Tuesday", "wed": "Wednesday", "thu": "Thursday", "fri": "Friday",
        "sat": "Saturday", "sun": "Sunday",
    ]

    static func ok(_ check: Check, _ title: String, _ detail: String) -> Row {
        Row(check: check, title: title, detail: detail, status: .ok, fix: nil)
    }

    static func fix(_ check: Check, _ title: String, _ detail: String, fix: String?) -> Row {
        Row(check: check, title: title, detail: detail, status: .fix, fix: fix)
    }
}
