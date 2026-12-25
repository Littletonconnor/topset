import Contracts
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
    /// The latest fit asked for: an earlier one that finishes later is dropped.
    @ObservationIgnored private var latest = 0

    /// Whether to ask how many days: setup or Settings gave fewer than two, and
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
        ready = found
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
        ready = found
        return true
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
        ready = found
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
