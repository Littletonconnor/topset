import Contracts
import Store

/// Set days or any days on a draft: switching keeps the days and their order.
extension PlanDraft {
    /// On any days: as many days as the lifter trains a week, with no weekdays.
    /// Days keep their exercises and order; new days get split names.
    func setDayCount(_ count: Int) {
        let target = min(max(count, 1), 7)
        var days = plan.days
        while days.count > target {
            let index = days.lastIndex { $0.prescriptions.isEmpty } ?? days.count - 1
            days.remove(at: index)
        }
        let names = Self.splitNames(target)
        while days.count < target {
            let taken = Set(days.map(\.name))
            let name = names.first { !taken.contains($0) } ?? "Day \(days.count + 1)"
            let key = PlanKeys.freeDayKey(name, taken: Set(days.map(\.dayKey)))
            days.append(ProgramDay(dayKey: key, name: name, weekday: nil, prescriptions: []))
        }
        for index in days.indices { days[index].weekday = nil }
        plan.days = days
    }

    /// Set days or any days. Any days drops the weekdays and keeps the order;
    /// set days gives each day a weekday, spread through the week.
    func setSchedule(_ schedule: PlanSchedule) {
        guard schedule != plan.schedule else { return }
        plan.schedule = schedule
        switch schedule {
        case .anyDays:
            plan.clearWeekdays()
        case .setDays:
            let spread = Self.spreadWeekdays(plan.days.count)
            for index in plan.days.indices { plan.days[index].weekday = spread[index] }
        }
    }

    /// Weekdays for n days, spaced through the week: Mon, Wed, Fri for three.
    static func spreadWeekdays(_ count: Int) -> [Weekday] {
        switch count {
        case ...1: [.mon]
        case 2: [.mon, .thu]
        case 3: [.mon, .wed, .fri]
        case 4: [.mon, .tue, .thu, .fri]
        case 5: [.mon, .tue, .wed, .fri, .sat]
        case 6: [.mon, .tue, .wed, .thu, .fri, .sat]
        default: Weekday.allCases
        }
    }

    /// Day names for a split of n days.
    static func splitNames(_ count: Int) -> [String] {
        switch count {
        case 1: ["Full Body"]
        case 2: ["Full Body A", "Full Body B"]
        case 3: ["Full Body A", "Full Body B", "Full Body C"]
        case 4: ["Upper A", "Lower A", "Upper B", "Lower B"]
        case 5: ["Push", "Pull", "Legs", "Upper", "Lower"]
        case 6: ["Push A", "Pull A", "Legs A", "Push B", "Pull B", "Legs B"]
        default: ["Push A", "Pull A", "Legs A", "Push B", "Pull B", "Legs B", "Arms"]
        }
    }
}
