import Contracts
import Foundation
import SwiftData
import Training

/// The squat, bench and deadlift a lifter can test, with what each is good for
/// now, for the page that sets a max day up.
public struct MaxDayPick: Hashable, Sendable, Identifiable {
    public let kind: MaxDay.Lift
    /// A catalog slug: the one the lifter does, else the usual one.
    public let exerciseID: String
    /// Nil until a hard set of the last 90 days gives one.
    public let maxLb: Double?

    public var id: MaxDay.Lift { kind }
    public var lift: MaxDayRun.Lift? {
        maxLb.map { MaxDayRun.Lift(kind: kind, exerciseID: exerciseID, maxLb: $0) }
    }

    /// The lifts that count as each, the usual one first.
    static func variants(_ kind: MaxDay.Lift) -> [String] {
        switch kind {
        case .squat: ["back-squat", "low-bar-back-squat", "high-bar-back-squat"]
        case .bench: ["barbell-bench-press"]
        case .deadlift: ["deadlift", "sumo-deadlift"]
        }
    }

    /// Read on a context of its own off the main actor: each lift's sets of 90 days.
    @concurrent
    public static func all(in container: ModelContainer, at now: Date = .now) async -> [MaxDayPick] {
        read(ModelContext(container), at: now)
    }

    nonisolated static func read(_ context: ModelContext, at now: Date) -> [MaxDayPick] {
        let plan = BlockReviewer(context: context).activeProgram()?.current?.plan
        let trained = Set(plan?.days.flatMap(\.prescriptions).map(\.exerciseID) ?? [])
        return MaxDay.Lift.allCases.map { kind in
            let known = variants(kind).map { id in
                (id: id, maxLb: LifterMax.recent(id, before: now, in: context) ?? plan?.maxLb(of: id))
            }
            // The one in the program, then the one with a max, then the usual one.
            let own =
                known.first { trained.contains($0.id) && $0.maxLb != nil } ?? known.first { $0.maxLb != nil }
                ?? known.first { trained.contains($0.id) } ?? known[0]
            return MaxDayPick(kind: kind, exerciseID: own.id, maxLb: own.maxLb)
        }
    }

    /// Whether a max day is on offer: a lifter new to it builds up for 12 weeks first.
    public static func isOffered(to athlete: Athlete?, in context: ModelContext, at now: Date = .now) -> Bool {
        guard athlete?.experience == .new else { return true }
        var descriptor = FetchDescriptor<Workout>(sortBy: [SortDescriptor(\.startedAt)])
        descriptor.fetchLimit = 1
        guard let first = Diagnostics.attempt({ try context.fetch(descriptor) })?.first else { return false }
        return now.timeIntervalSince(first.startedAt) >= Double(MaxDay.lifting * 7) * 86_400
    }

    /// The days that can be picked: three weeks from now to four months.
    public static func dates(from now: Date = .now, calendar: Calendar = .current) -> ClosedRange<Date> {
        let today = calendar.startOfDay(for: now)
        let day = { (after: Int) in calendar.date(byAdding: .day, value: after, to: today) ?? today }
        return day(MaxDay.shortest * 7)...day(120)
    }

    /// The first Saturday with all six weeks before it.
    public static func usualDate(from now: Date = .now, calendar: Calendar = .current) -> Date {
        let today = calendar.startOfDay(for: now)
        let full = calendar.date(byAdding: .day, value: MaxDay.weeks * 7 - 1, to: today) ?? today
        let ahead = (7 - calendar.component(.weekday, from: full) + 7) % 7
        return calendar.date(byAdding: .day, value: ahead, to: full) ?? full
    }
}

/// The weeks to the day for one lift, for the picture and the words under it.
public struct MaxDayWeek: Hashable, Sendable, Identifiable {
    /// 1 to 6 in the build-up; a shorter one starts later.
    public let week: Int
    /// The week's heaviest weight; the last week's is the third attempt.
    public let loadLb: Double
    public var id: Int { week }
    public var isDay: Bool { week == MaxDay.weeks }

    public static func all(_ lift: MaxDayRun.Lift, from first: Int, gym: GymInput) -> [MaxDayWeek] {
        guard let exercise = Catalog.exercise(lift.exerciseID) else { return [] }
        return (first...MaxDay.weeks).map { week in
            let dose = MaxDay.heavy(week: week)
            let load =
                week == MaxDay.weeks
                ? lift.attempts().loads.last ?? lift.maxLb
                : ProgramSpec.load(pct: dose.single ?? dose.pct, maxLb: lift.maxLb, exercise: exercise, gym: gym)
            return MaxDayWeek(week: week, loadLb: load)
        }
    }
}

extension ProgramBook {
    /// The first workout of a build-up not started yet. With no program it is
    /// one of the two days a week that `twoDays` makes.
    public func firstWorkout(of run: MaxDayRun, at now: Date = .now) -> Date? {
        guard let program = runningProgram(at: now), let days = program.current?.plan.days,
            let calendar = program.calendar
        else {
            let out = run.daysOut(on: run.firstDate)
            let first = (0...out).reversed().first { $0 % 7 == 0 || $0 % 7 == MaxDay.lastLight }
            return first.flatMap { Calendar.current.date(byAdding: .day, value: out - $0, to: run.firstDate) }
        }
        return MaxDayWeeks(run: run, days: days, calendar: calendar).firstWorkout
    }

    /// What to ask about a build-up that went off track: a week with none of
    /// the lifts, or one of them hurting. Nil once answered this week.
    public func maxDayAsk(at now: Date = .now) -> MaxDayAsk? {
        guard let run = MaxDayRun.current(defaults, at: now), let week = run.week(on: now) else { return nil }
        if let kept = run.keptOn.flatMap({ LocalDate.date(from: $0) }), now.timeIntervalSince(kept) < 7 * 86_400 {
            return nil
        }
        let testing = run.testing(defaults)
        if let hurt = run.lifts.first(where: { !testing.contains($0) }) { return MaxDayAsk(run: run, hurtID: hurt.id) }
        // A light last week is no time to add one.
        guard week < MaxDay.weeks else { return nil }
        let since = now.addingTimeInterval(-Self.quietDays * 86_400)
        guard run.firstDate <= since else { return nil }
        let recent = Diagnostics.attempt {
            try context.fetch(WorkoutQuery.completed(in: DateInterval(start: since, end: now)))
        }
        let ids = Set(testing.map(\.exerciseID))
        let isTrained = (recent ?? []).contains { $0.exercises.contains { ids.contains($0.exerciseID) } }
        return isTrained ? nil : MaxDayAsk(run: run, hurtID: nil)
    }

    /// Past this with none of the lifts trained, a week was missed.
    private static let quietDays = 9.0
}

/// Whether to move a max day a week later, and why.
public struct MaxDayAsk: Hashable, Sendable {
    public let run: MaxDayRun
    /// The lift that hurts; nil after a week with none of them trained.
    public let hurtID: String?

    /// The day a week later.
    public var laterDate: Date { Calendar.current.date(byAdding: .day, value: 7, to: run.date) ?? run.date }
}
