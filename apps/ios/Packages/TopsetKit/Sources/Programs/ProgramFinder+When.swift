import Contracts
import Foundation
import Store
import Training

/// Set days or any days, which ones, and the start date, chosen on a ready-made program's page.
extension ProgramFinder {
    /// A program written for certain days, such as Saturday and Sunday, stays on them.
    var picksDays: Bool { ready?.program.weekdays == nil }

    /// The date picked, or the first good one: today on any days or a training day, else Monday.
    func startOn(_ days: [ProgramDay], now: Date = .now) -> Date {
        picked.map { max($0, Calendar.current.startOfDay(for: now)) }
            ?? ProgramCalendar.defaultStart(for: days, now: now)
    }

    /// How many days a week the program can run on, with the plan on screen as one of them.
    func dayCounts(with plan: ProgramSpec) -> [Int] {
        (ready?.dayCounts ?? []).union(kept.keys).union([plan.days.count]).sorted()
    }

    /// "This program runs 2, 3 or 4 days a week." while the days picked are too few or too many for it.
    func daysNeeded(for plan: ProgramSpec) -> String? {
        let counts = dayCounts(with: plan)
        guard let pending, !counts.contains(pending.count) else { return nil }
        let list = counts.map(String.init).formatted(.list(type: .or))
        return counts.max() == 1
            ? String(localized: "This program runs 1 day a week.")
            : String(localized: "This program runs \(list) days a week.")
    }

    /// `plan` on set days or any days, its first day the first one trained from the start date.
    func laidOut(_ plan: ProgramSpec, _ schedule: PlanSchedule, now: Date = .now) -> ProgramSpec {
        var plan = plan
        guard schedule == .setDays || !picksDays else {
            plan.schedule = .anyDays
            plan.clearWeekdays()
            return plan
        }
        plan.schedule = .setDays
        var weekdays = plan.days.compactMap(\.weekday)
        if weekdays.count != plan.days.count {
            weekdays = ReadyProgram.spread(plan.days.count, over: input?.weekdays ?? [])
            plan = plan.linedUp(on: weekdays, from: now)
        }
        return plan.linedUp(on: weekdays, from: startOn(plan.days, now: now))
    }

    /// As many days a week as asked, spread over the ones the lifter trains.
    func train(days: Int, from plan: ProgramSpec) async -> ProgramSpec? {
        await train(on: ReadyProgram.spread(days, over: input?.weekdays ?? []), from: plan)
    }
}
