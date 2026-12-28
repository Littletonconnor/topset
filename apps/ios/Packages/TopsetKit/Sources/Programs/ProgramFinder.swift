import Contracts
import Foundation
import Observation
import Store
import Training

/// Find my program's answers and the ready-made program they lead to, while
/// the New program sheet is open. Programs are fitted off the main actor; when
/// a second tap lands before the first one's program is ready, the last one counts.
@MainActor
@Observable
final class ProgramFinder {
    private(set) var ready: ReadyProgram?
    /// Who it is fitted to: the profile, and the days asked for here.
    private(set) var input: ReadyProgram.Input?
    /// `input` with the equipment the program is written for, when it has its own.
    var fitted: ReadyProgram.Input? { ready.flatMap { input?.using($0.program) } }
    /// The program a new lifter asked for: they get First Full Body, and this one next.
    private(set) var after: String?
    /// The start date the lifter picked; nil until they do.
    var picked: Date?
    /// Weekdays tapped that the plan isn't on yet: too few or too many for the program, or being fitted.
    private(set) var pending: [Weekday]?
    /// The plan as it stood at each number of days a week, so going back to one brings its swaps back.
    private(set) var kept: [Int: ProgramSpec] = [:]
    /// The latest fit asked for: an earlier one that finishes later is dropped.
    @ObservationIgnored private var latest = 0

    /// Whether to ask how many days: Settings gave fewer than two, and
    /// the answer doesn't set them.
    func needsDays(_ want: ReadyPrograms.Want, athlete: Athlete?) -> Bool {
        want != .lessTime && (athlete?.trainingDays.count ?? 0) < 2
    }

    /// Finds the program for an answer, on `days` a week when that was asked. False when nothing
    /// fits or a later tap took over.
    func find(_ want: ReadyPrograms.Want, days: Int? = nil, athlete: Athlete?) async -> Bool {
        var input = ReadyProgram.Input(athlete: athlete)
        if let days { input.weekdays = ReadyProgram.usualDays(days) }
        if want == .lessTime { input.weekdays = ReadyProgram.spread(2, over: input.weekdays) }
        let lifter = input
        guard let found = await newest({ await ReadyProgram.find(want, for: lifter) }) else { return false }
        self.input = input
        show(found)
        let asked = want == .lessTime ? nil : ReadyProgram.asked(want)
        after = input.experience == .new && asked?.id != found.program.id ? asked?.name : nil
        return true
    }

    private var weeks: Int {
        let asked = input?.weeks ?? BlockChoices.defaultWeeks
        return ready.map { ReadyProgram.weeks(asked, of: $0.program) } ?? asked
    }

    /// The muscles to bring up and the length, as Focus and length shows them.
    var block: BlockChoices {
        BlockChoices(
            goal: ready?.program.goal ?? .general, focus: input?.focus ?? [], weekdays: input?.weekdays ?? [],
            sessionMinutes: input?.sessionMinutes, weeks: weeks)
    }

    /// Fits the same program again with muscles to bring up or another length.
    /// The choices show at once; the program follows.
    func adjust(_ block: BlockChoices) async -> Bool {
        guard let program = ready?.program, var input else { return false }
        input.focus = block.focus
        input.weeks = block.weeks
        self.input = input
        let lifter = input
        guard let found = await newest({ await ReadyProgram.fit(program, for: lifter) }) else { return false }
        show(found)
        return true
    }

    /// Moves `plan` onto the weekdays tapped, fitting the program again when there are more or fewer of them.
    /// Nil while the program can't run on that many, or when a later tap took over.
    func train(on weekdays: [Weekday], from plan: ProgramSpec) async -> ProgramSpec? {
        guard let ready, var input else { return nil }
        // Any fit still running was for days no longer wanted.
        latest += 1
        input.weekdays = weekdays.sorted()
        if weekdays.count == plan.days.count {
            pending = nil
            self.input = input
            return plan.linedUp(on: weekdays, from: .now)
        }
        kept[plan.days.count] = plan
        if let before = kept[weekdays.count] {
            pending = nil
            self.input = input
            return before.linedUp(on: weekdays, from: .now)
        }
        pending = weekdays
        guard ready.dayCounts.contains(weekdays.count) else { return nil }
        let lifter = input
        guard let found = await newest({ await ReadyProgram.fit(ready.program, for: lifter) }) else { return nil }
        self.input = input
        self.ready = found
        pending = nil
        return found.plan
    }

    /// Leaves the days tapped but not taken up, for the ones the plan is on.
    func dropPending() {
        latest += 1
        pending = nil
    }

    /// A program found, picked or fitted to other muscles: plans kept for other days no longer match it.
    private func show(_ found: ReadyProgram) {
        ready = found
        pending = nil
        kept = [:]
    }

    /// Fits a program picked from the library, to every day the lifter trains. Opened without the two
    /// questions, a lifter whose days aren't known gets its week nearest three days.
    func change(to program: ReadyPrograms.Program, athlete: Athlete?) async -> Bool {
        var input = self.input ?? ReadyProgram.Input(athlete: athlete)
        if input.weekdays.isEmpty {
            input.weekdays = ReadyProgram.usualDays(max(3, program.version(days: 3).days.count))
        }
        let days = athlete?.trainingDays ?? []
        if days.count > input.weekdays.count { input.weekdays = days.sorted() }
        let lifter = input
        guard let found = await newest({ await ReadyProgram.fit(program, for: lifter) }) else { return false }
        // A muscle this program's equipment has no lift for isn't brought up.
        input.focus.removeAll { !found.focusChoices.contains($0) }
        self.input = input
        show(found)
        after = nil
        return true
    }

    /// What `fit` finds, or nil when another fit was asked for while it ran.
    private func newest(_ fit: () async -> ReadyProgram?) async -> ReadyProgram? {
        latest += 1
        let turn = latest
        let found = await fit()
        return turn == latest ? found : nil
    }
}
