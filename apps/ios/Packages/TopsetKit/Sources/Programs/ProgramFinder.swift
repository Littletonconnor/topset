import Contracts
import Observation
import Store
import Training

/// Find my program's answers and the ready-made program they lead to, while
/// the New program sheet is open.
@MainActor
@Observable
final class ProgramFinder {
    private(set) var ready: ReadyProgram?
    /// Who it is fitted to: the profile, and the days asked for here.
    private(set) var input: ReadyProgram.Input?
    /// The program a new lifter asked for: they get First Full Body, and this one next.
    private(set) var after: String?

    /// Whether to ask how many days: setup or Settings gave fewer than two, and
    /// the answer doesn't set them.
    func needsDays(_ want: ReadyPrograms.Want, athlete: Athlete?) -> Bool {
        want != .lessTime && (athlete?.trainingDays.count ?? 0) < 2
    }

    /// Finds the program for an answer, on `days` a week when that was asked. False when nothing fits.
    func find(_ want: ReadyPrograms.Want, days: Int? = nil, athlete: Athlete?) -> Bool {
        var input = ReadyProgram.Input(athlete: athlete)
        if let days { input.weekdays = ReadyProgram.usualDays(days) }
        if want == .lessTime { input.weekdays = ReadyProgram.spread(2, over: input.weekdays) }
        guard let found = ReadyProgram.make(want, for: input) else { return false }
        self.input = input
        ready = found
        let asked = want == .lessTime ? nil : ReadyProgram.asked(want)
        after = input.experience == .new && asked?.id != found.program.id ? asked?.name : nil
        return true
    }

    /// The muscles to bring up and the length, as Focus and length shows them.
    var block: BlockChoices {
        BlockChoices(
            goal: ready?.program.goal ?? .general, focus: input?.focus ?? [], weekdays: input?.weekdays ?? [],
            sessionMinutes: input?.sessionMinutes, weeks: input?.weeks ?? BlockChoices.defaultWeeks)
    }

    /// Fits the same program again with muscles to bring up or another length.
    func adjust(_ block: BlockChoices) -> Bool {
        guard let ready, var input else { return false }
        input.focus = block.focus
        input.weeks = block.weeks
        guard let found = ReadyProgram.make(ready.program, for: input) else { return false }
        self.input = input
        self.ready = found
        return true
    }

    /// Fits a program picked from the list instead, to every day the lifter trains.
    func change(to program: ReadyPrograms.Program, athlete: Athlete?) -> Bool {
        guard var input else { return false }
        let days = athlete?.trainingDays ?? []
        if days.count > input.weekdays.count { input.weekdays = days.sorted() }
        guard let found = ReadyProgram.make(program, for: input) else { return false }
        self.input = input
        ready = found
        after = nil
        return true
    }
}
