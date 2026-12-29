import Contracts
import Foundation
import Store
import Training

/// Fill these days for me: the ready-made program for the lifter's goal, poured
/// into the days that have no lifts yet. Everything it adds is edited like any other day.
extension PlanDraft {
    var hasEmptyDays: Bool { plan.days.contains { $0.prescriptions.isEmpty } }

    /// What is still to do before the review, once some days have lifts: "Choose exercises for Push A to go on."
    var emptyDaysNote: String? {
        let empty = plan.days.filter(\.prescriptions.isEmpty)
        guard let first = empty.first, empty.count < plan.days.count else { return nil }
        return empty.count == 1
            ? String(localized: "Choose exercises for \(first.name) to go on.")
            : String(localized: "Choose exercises for the \(empty.count) empty days to go on.")
    }

    /// What the ready-made programs read: the lifter's gym and limits, on the days this draft trains.
    func fillInput(_ athlete: Athlete?) -> ReadyProgram.Input {
        var input = ReadyProgram.Input(athlete: athlete)
        input.weekdays = weekdays.isEmpty ? ReadyProgram.usualDays(plan.days.count) : weekdays.sorted()
        return input
    }

    /// The ready-made program to fill from, by the draft's goal.
    var fillWant: ReadyPrograms.Want { goal == .strength ? .strength : .muscle }

    /// Gives each empty day the lifts of the ready-made day in the same place. A week with more
    /// days than the ready-made one goes on with the days whose place was already filled, then
    /// repeats one from two days before, so no day is left empty and none follows itself.
    /// Days with lifts stay as they are, and so does a name the lifter typed.
    func fillEmptyDays(from ready: ProgramSpec) {
        var days = plan.days
        let given = Set((1...7).flatMap { Self.splitNames($0) } + days.indices.map { "Day \($0 + 1)" })
        guard !ready.days.isEmpty else { return }
        var unused = ready.days.indices.filter { days.indices.contains($0) && !days[$0].prescriptions.isEmpty }
        for index in days.indices where days[index].prescriptions.isEmpty {
            let place =
                ready.days.indices.contains(index)
                ? index : unused.isEmpty ? max(index - 2, 0) % ready.days.count : unused.removeFirst()
            let source = ready.days[place]
            if given.contains(days[index].name), !days.contains(where: { $0.name == source.name }) {
                days[index].name = source.name
            }
            var taken = PlanKeys.slotKeys(of: days)
            for var item in source.prescriptions {
                item.slotKey = PlanKeys.nextSlotKey(dayKey: days[index].dayKey, taken: taken)
                taken.insert(item.slotKey)
                days[index].prescriptions.append(item)
            }
        }
        plan.days = days
    }
}
