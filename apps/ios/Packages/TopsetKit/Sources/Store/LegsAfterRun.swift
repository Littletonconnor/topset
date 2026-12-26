import Contracts
import Foundation
import Training

/// A leg day too close to a long or hard run, and the ways to give the legs a
/// day: another day this week, that day every week, or fewer sets.
public struct LegsAfterRun: Equatable, Sendable, Identifiable {
    /// The run that asks for it.
    public enum Cause: Equatable, Sendable {
        /// One already run, and whether it was a long one or a shorter hard one.
        case ran(on: Date, metres: Double, exerciseID: String, isLong: Bool)
        /// The usual long run, the day after leg day.
        case usual(on: Date)
    }

    /// One of the ways, as the sheet lists them.
    public enum Fix: Equatable, Sendable, Identifiable {
        /// Leg day runs on this date, and the workout planned there, if any, on leg day's.
        case move(to: Date, with: ProgramDay?)
        /// The same from this week on.
        case everyWeek(to: Date, with: ProgramDay?)
        /// On any days: a workout without legs goes first.
        case first(ProgramDay)
        /// Leg day stays, with two sets of each leg lift.
        case fewerSets

        public var id: String {
            switch self {
            case .move: "move"
            case .everyWeek: "every-week"
            case .first: "first"
            case .fewerSets: "fewer-sets"
            }
        }
    }

    /// One date for the sheet's picture.
    public struct Peg: Equatable, Sendable {
        public let date: Date
        public let lifts: Int
        /// The workout's name; nil on a day with none.
        public let name: String?
        public let hasLegs: Bool
        public let isDone: Bool
        /// The run stands here: the one done, or the usual one.
        public let hasRun: Bool

        public init(date: Date, lifts: Int, name: String?, hasLegs: Bool, isDone: Bool, hasRun: Bool) {
            self.date = date
            self.lifts = lifts
            self.name = name
            self.hasLegs = hasLegs
            self.isDone = isDone
            self.hasRun = hasRun
        }
    }

    /// What a leg lift is cut to.
    static let sets = 2

    /// The leg day.
    public let day: ProgramDay
    public let date: Date
    /// Its program week, which starts tomorrow when leg day opens a new one.
    public let week: Int
    public let today: Date
    public let cause: Cause
    /// How many of the last four of the run's weekday were long.
    public let longRuns: Int
    /// The best first.
    public let fixes: [Fix]
    /// Seven dates from the run on; none on any days.
    public let pegs: [Peg]

    public init(
        day: ProgramDay, date: Date, week: Int, today: Date, cause: Cause, longRuns: Int, fixes: [Fix], pegs: [Peg]
    ) {
        self.day = day
        self.date = date
        self.week = week
        self.today = today
        self.cause = cause
        self.longRuns = longRuns
        self.fixes = fixes
        self.pegs = pegs
    }

    public var id: String { "\(week)/\(day.dayKey)" }
    public var best: Fix { fixes.first ?? .fewerSets }

    /// Leg day's share of sets that fewer sets takes off, in whole lifts of its stack.
    public var liftsCut: Int {
        let all = day.prescriptions.map(\.sets).reduce(0, +)
        let cut = Self.lifts(of: day).map { $0.sets - Self.sets }.reduce(0, +)
        let lifts = day.prescriptions.count
        guard cut > 0, lifts > 1 else { return 0 }
        return min(max(Int((Double(lifts * cut) / Double(all)).rounded()), 1), lifts - 1)
    }

    /// The same offer less one of its ways; nil with none left.
    func without(_ fix: Fix) -> LegsAfterRun? {
        let left = fixes.filter { $0 != fix }
        guard !left.isEmpty else { return nil }
        return LegsAfterRun(
            day: day, date: date, week: week, today: today, cause: cause, longRuns: longRuns, fixes: left, pegs: pegs)
    }

    /// The lifts that lose sets when the day stays put.
    static func lifts(of day: ProgramDay) -> [Prescription] {
        day.prescriptions.filter { $0.sets > sets && WeekMoves.isLegLift($0) }
    }
}

extension LegsAfterRun.Cause {
    var date: Date {
        switch self {
        case .ran(let date, _, _, _), .usual(let date): date
        }
    }

    /// True for one already run.
    var isRun: Bool {
        if case .ran = self { return true }
        return false
    }
}

extension LegsAfterRun {
    /// The program's days with leg day on another weekday, and the workout there on leg day's.
    static func trading(
        _ legs: ProgramDay, to weekday: Weekday, with other: ProgramDay?, in days: [ProgramDay]
    ) -> [ProgramDay] {
        days.map { day in
            var day = day
            if day.dayKey == legs.dayKey {
                day.weekday = weekday
            } else if day.dayKey == other?.dayKey {
                day.weekday = legs.weekday
            }
            return day
        }
    }
}

extension RunSummary {
    /// The run as the legs feel it; nil when it wasn't timed.
    var tiring: TiringRuns.Run? {
        seconds.map { TiringRuns.Run(localDate: localDate, seconds: $0, effort: effort) }
    }
}
