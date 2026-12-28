import Contracts
import Foundation
import SwiftData
import Training

/// Eight to thirteen days without a workout while the program's weeks went by:
/// long enough to miss one, too short for the program to wait. The lifter is
/// asked once whether to pick it up where they left off or go on.
public struct TimeOff: Equatable, Sendable {
    /// The week to pick up at: the one left unfinished, or the first one missed.
    public let week: Int
    /// The week the calendar is in now; nil once it is past the last one.
    public let now: Int?
    /// The workouts done in each week, week 1 first.
    public let done: [Int]
    /// The last day of the program if it goes on, and if it is picked up today.
    public let ends: Date
    public let endsPickedUp: Date

    public init(week: Int, now: Int?, done: [Int], ends: Date, endsPickedUp: Date) {
        self.week = week
        self.now = now
        self.done = done
        self.ends = ends
        self.endsPickedUp = endsPickedUp
    }

    /// Some of the week was done before the break.
    public var isUnfinished: Bool { done.indices.contains(week - 1) && done[week - 1] > 0 }
}

extension ProgramBook {
    /// Fewer days than this and a week with one workout in it is still on time.
    static let timeOffDays = 8
    /// The program and the day it was last trained on, once the lifter chose to go on.
    public static let wentOnKey = "timeOff.wentOn"

    /// The question to ask today, or nil: while the lifter trains, when no week was missed, once
    /// answered, and from two weeks on, when the program waits without asking.
    public func timeOff(of program: Program, at now: Date = .now) -> TimeOff? {
        guard program.status == .active, let plan = program.current?.plan, let calendar = program.calendar,
            calendar.hasStarted(now: now), let last = lastTrained(in: calendar)
        else { return nil }
        let days = LocalDay.daysBetween(LocalDate.string(for: last), LocalDate.string(for: now))
        let current = calendar.week(of: now)
        guard (Self.timeOffDays..<Self.layoffDays).contains(days),
            defaults.string(forKey: Self.wentOnKey) != Self.breakID(program, last: last),
            let week = nextWeek(of: program, stoppedAt: last), week < current,
            // Only its last week was left when the break began: the block is done.
            week < calendar.weeks || current <= calendar.weeks
        else { return nil }
        let programID: String? = program.id
        let completed = Workout.Status.completed.rawValue
        let own = FetchDescriptor<Workout>(
            predicate: #Predicate { $0.programID == programID && $0.statusRaw == completed })
        let log = ProgramLog(programID: program.id, workouts: Diagnostics.attempt { try context.fetch(own) } ?? [])
        let left = 7 * (calendar.weeks - week + 1) - 1
        return TimeOff(
            week: week, now: current <= calendar.weeks ? current : nil,
            done: calendar.doneByWeek(days: plan.days, log: log), ends: calendar.lastDate(week: calendar.weeks),
            endsPickedUp: calendar.adding(left, to: now))
    }

    /// Starts the week left off at today; the days away count in no week.
    public func pickUp(_ program: Program, after timeOff: TimeOff, on day: Date = .now) {
        guard let calendar = program.calendar, let last = lastTrained(in: calendar) else { return }
        program.resumes.append(ProgramResume(stopped: last, resumed: day, week: timeOff.week))
        moved(program, at: day)
        Diagnostics.note(
            "program picked up after a missed week", area: "programs",
            ["week": .int(timeOff.week), "weeks_back": .int(calendar.week(of: day) - timeOff.week)])
    }

    /// Undoes `pickUp`: the program is back in the week its calendar was in.
    public func undoPickUp(_ program: Program, on day: Date = .now) {
        guard program.resumes.last?.resumedOn == LocalDate.string(for: day) else { return }
        program.resumes.removeLast()
        moved(program, at: day)
    }

    /// Leaves the missed week out. The program's dates stay, and this break is not asked about again.
    public func goOn(_ program: Program, at now: Date = .now) {
        guard let calendar = program.calendar, let last = lastTrained(in: calendar) else { return }
        defaults.set(Self.breakID(program, last: last), forKey: Self.wentOnKey)
        Diagnostics.note("program went on after a missed week", area: "programs")
        // A phase whose day came while the question was open starts now.
        startWaiting(at: now)
    }

    /// Undoes `goOn`: Today asks again.
    public func undoGoOn() { defaults.removeObject(forKey: Self.wentOnKey) }

    private static func breakID(_ program: Program, last: Date) -> String {
        "\(program.id)/\(LocalDate.string(for: last))"
    }

    private func moved(_ program: Program, at day: Date) {
        program.updatedAt = day
        upload(program, at: day)
        relinkPhases(after: program, at: day)
        save()
        refitMaxDay(at: day)
    }
}
