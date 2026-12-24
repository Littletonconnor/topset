import Foundation
import SwiftData
import Training

/// Coming back after a break: two weeks without a workout while a program
/// runs. The program waits where it was, so the lifter picks a week up again
/// rather than returning to one they never trained for.
public struct Layoff: Equatable, Sendable {
    /// The program week to pick up at, and how many the program has.
    public let week: Int
    public let weeks: Int
    /// True once the break is long enough that every first load back is lighter.
    public let isLighter: Bool

    public init(week: Int, of weeks: Int, isLighter: Bool = false) {
        self.week = week
        self.weeks = weeks
        self.isLighter = isLighter
    }
}

extension ProgramBook {
    /// Days without a workout before Today offers to pick the program up again.
    static let layoffDays = 14

    /// The break the lifter is coming back from, or nil while they train,
    /// before the program starts, and once a program was all but finished.
    public func layoff(of program: Program, at now: Date = .now) -> Layoff? {
        guard program.status == .active, let calendar = program.calendar, calendar.hasStarted(now: now),
            let last = lastTrained(in: calendar),
            case let days = LocalDay.daysBetween(LocalDate.string(for: last), LocalDate.string(for: now)),
            days >= Self.layoffDays, let week = nextWeek(of: program, stoppedAt: last)
        else { return nil }
        // In its last week when the break began: the block is done, not waiting.
        guard week < calendar.weeks || calendar.week(of: now) <= calendar.weeks else { return nil }
        return Layoff(
            week: week, of: calendar.weeks,
            isLighter: SessionStart.isBack(last: LocalDate.string(for: last), today: LocalDate.string(for: now)))
    }

    /// Picks the running program up after a break: the week `layoff` names
    /// starts today, and the days away count in no week.
    public func pickUp(_ program: Program, on day: Date = .now) {
        guard let layoff = layoff(of: program, at: day), let calendar = program.calendar,
            let last = lastTrained(in: calendar)
        else { return }
        carryOn(program, from: layoff.week, stoppedOn: last, on: day)
        program.updatedAt = day
        upload(program, at: day)
        save()
        Diagnostics.note("program picked up after a break", area: "programs", ["week": .int(layoff.week)])
    }

    /// The last day the program was trained on: the newest workout of any
    /// kind, or the day the program last started when none came after it.
    private func lastTrained(in calendar: ProgramCalendar) -> Date? {
        var descriptor = WorkoutQuery.completed()
        descriptor.fetchLimit = 1
        let newest = Diagnostics.attempt { try context.fetch(descriptor) }?.first?.startedAt
        return [newest, calendar.runs.last?.from].compactMap { $0 }.max()
    }
}
