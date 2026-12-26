import Contracts
import Foundation
import Training

/// The build-up to a max day, kept on this phone: the day, the lifts tested
/// with the max each builds from, and what happened on it. The program itself
/// is never rewritten: its workouts are fitted to the day as they open.
public struct MaxDayRun: Codable, Hashable, Sendable {
    public struct Lift: Codable, Hashable, Sendable, Identifiable {
        public var kind: MaxDay.Lift
        /// A catalog slug: the squat, bench or deadlift the lifter does.
        public var exerciseID: String
        /// The max the weeks take their percents of.
        public var maxLb: Double
        /// The max week 5's heavy rep showed; nil until then.
        public var shownLb: Double?
        /// Weights missed on the day, in order.
        public var missed: [Double] = []
        /// The heaviest attempt made on the day.
        public var bestLb: Double?

        public var id: String { exerciseID }

        public init(kind: MaxDay.Lift, exerciseID: String, maxLb: Double) {
            self.kind = kind
            self.exerciseID = exerciseID
            self.maxLb = maxLb
        }

        /// The day's three weights, from what week 5 showed, else from the max it started at.
        public func attempts(unit: WeightUnit = .current) -> MaxDay.Attempts {
            MaxDay.Attempts(maxLb: shownLb ?? maxLb, step: LifterMax.round(unit))
        }

        /// What the lift is good for now.
        var nowLb: Double { bestLb ?? shownLb ?? maxLb }
    }

    /// "2027-02-06".
    public var day: String
    /// The first day its weights apply.
    public var startedOn: String
    public var lifts: [Lift]
    /// The max day's own workout, once it is started.
    public var workoutID: String?
    public var isDone = false
    /// The rest days it put in the program, for taking them back out.
    var restIDs: [String] = []
    /// The two-day program it made for a lifter with none.
    var ownProgramID: String?
    /// How many weeks it added to the running program, so it doesn't end before the day.
    var added: Added?
    /// The day the lifter kept the date after a week away or something that hurt.
    var keptOn: String?

    struct Added: Codable, Hashable, Sendable {
        var programID: String
        var from: Int
        var to: Int
    }

    static let key = "maxDay.run"
    /// Moves with every change, so Today knows to look again.
    public static let changedAtKey = "maxDay.changedAt"

    public init(day: Date, startedOn: Date, lifts: [Lift]) {
        self.day = LocalDate.string(for: day)
        self.startedOn = LocalDate.string(for: startedOn)
        self.lifts = lifts
    }

    public var date: Date { LocalDate.date(from: day) ?? .distantPast }
    var firstDate: Date { LocalDate.date(from: startedOn) ?? .distantPast }

    /// Days from a date to the day: 0 on it, below 0 after.
    public func daysOut(on date: Date = .now, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: self.date))
            .day ?? 0
    }

    /// 1 to 6 on a day of the build-up; nil before it, and from the day on.
    public func week(on date: Date = .now) -> Int? {
        date < firstDate ? nil : MaxDay.week(daysOut: daysOut(on: date))
    }

    /// The build-up's first week: 1 with six weeks to go, 3 with four.
    public var firstWeek: Int { week(on: firstDate) ?? 1 }

    /// The day after, the app still offers the attempts; then the date has gone by.
    static let lateDays = 1

    /// The day is over, done or not.
    public func isOver(at date: Date = .now) -> Bool { isDone || daysOut(on: date) < -Self.lateDays }

    // MARK: On this phone

    /// The build-up under way or its day; nil once that is over.
    public static func current(_ defaults: UserDefaults = .standard, at date: Date = .now) -> MaxDayRun? {
        read(defaults).flatMap { $0.isOver(at: date) ? nil : $0 }
    }

    static func read(_ defaults: UserDefaults) -> MaxDayRun? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return Diagnostics.attempt { try JSONDecoder().decode(MaxDayRun.self, from: data) }
    }

    func save(_ defaults: UserDefaults) {
        guard let data = Diagnostics.attempt({ try JSONEncoder().encode(self) }) else { return }
        defaults.set(data, forKey: Self.key)
        Self.touch(defaults)
    }

    static func forget(_ defaults: UserDefaults) {
        defaults.removeObject(forKey: key)
        touch(defaults)
    }

    private static func touch(_ defaults: UserDefaults) {
        defaults.set(Date.now.timeIntervalSince1970, forKey: changedAtKey)
    }
}

extension MaxDayRun {
    /// What Today leads with in the last days.
    public enum Today: Hashable, Sendable {
        /// The day before, or two: rest.
        case rest
        /// The day itself, or the day after when it was missed.
        case day
    }

    public func today(at date: Date = .now, defaults: UserDefaults = .standard) -> Today? {
        guard !isDone, !testing(defaults).isEmpty else { return nil }
        switch daysOut(on: date) {
        case 1..<MaxDay.lastLight: return .rest
        case -Self.lateDays...0: return .day
        default: return nil
        }
    }

    /// The lifts still in it: one on hold because something hurts sits out.
    public func testing(_ defaults: UserDefaults = .standard) -> [Lift] {
        let hurt = Set(SoreLift.all(defaults).filter(\.isOnHold).map(\.id))
        return lifts.filter { !hurt.contains($0.exerciseID) }
    }
}
