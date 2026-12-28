import Contracts
import Foundation
import Training
import os

/// A ready-made program fitted to one lifter: their days, their gym, their
/// limits and their time. The programs are written by hand in
/// packages/catalog/programs.json; `ReadyPrograms` picks one and swaps what
/// the gym lacks. Five weeks that build, then a deload. Nothing here needs an AI.
public struct ReadyProgram: Hashable, Sendable {
    /// The most days a week a program is planned over.
    static let maxDays = 6

    public let program: ReadyPrograms.Program
    public let plan: ProgramSpec
    /// The muscles its equipment can bring up, worked out once as it is fitted.
    public let focusChoices: [BlockChoices.Focus]
    /// How many days a week it can run for this lifter: 2, 3, 4 or 5.
    public let dayCounts: Set<Int>

    /// The one program for the lifter's answers.
    public static func make(_ want: ReadyPrograms.Want, for input: Input) -> ReadyProgram? {
        library.pick(want, days: input.weekdays.count, experience: input.experience, kit: input.kit)
            .flatMap { make($0, for: input) }
    }

    /// The program an answer names for a lifter past their first year.
    public static func asked(_ want: ReadyPrograms.Want) -> ReadyPrograms.Program? {
        library.pick(want, days: maxDays, experience: .intermediate)
    }

    /// `program` fitted to the lifter, or nil when they have no days or nothing fits.
    public static func make(_ program: ReadyPrograms.Program, for input: Input) -> ReadyProgram? {
        guard !input.weekdays.isEmpty else { return nil }
        var input = input.using(program)
        let choices = input.focusChoices
        input.focus.removeAll { !choices.contains($0) }
        let fitted = library.week(program, days: min(maxDays, input.weekdays.count), for: input.lifter)
        let muscles = input.focus.flatMap(\.muscles)
        let week = library.focused(fitted, on: muscles, goal: program.goal, for: input.lifter)
        guard !week.isEmpty else { return nil }
        let weekdays = fixedDays(program) ?? spread(week.count, over: input.weekdays)
        let days = zip(week, weekdays).map { day, weekday in
            let planned = ProgramDay(
                dayKey: "", name: day.name, weekday: weekday, prescriptions: day.lifts.map(prescription))
            return trimmed(planned, to: input.sessionMinutes, keeping: Set(muscles.map(\.rawValue)))
        }
        let weeks = weeks(input.weeks, of: program)
        let plan = ProgramSpec(
            name: program.name, goal: program.goal.rawValue, weeks: weeks,
            deload: PlanDeload(weeks: lighterWeeks(weeks, of: program)), ramp: true, progression: .double(),
            focus: input.focus.compactMap(\.muscles.first?.rawValue), days: PlanKeys.assigningKeys(days))
        return ReadyProgram(
            program: program, plan: plan, focusChoices: choices, dayCounts: dayCounts(program, for: input))
    }

    /// The lengths of week it is written for that still hold with the equipment and limits the lifter has.
    private static func dayCounts(_ program: ReadyPrograms.Program, for input: Input) -> Set<Int> {
        let written = program.versions.map(\.days.count)
        guard written.count > 1 else { return Set(written) }
        return Set(written.filter { library.week(program, days: $0, for: input.lifter).count == $0 })
    }

    /// The one program for the lifter's answers, picked and fitted off the main
    /// actor so the tap that asks for it never waits.
    @concurrent
    public static func find(_ want: ReadyPrograms.Want, for input: Input) async -> ReadyProgram? {
        make(want, for: input)
    }

    /// `program` fitted to the lifter off the main actor.
    @concurrent
    public static func fit(_ program: ReadyPrograms.Program, for input: Input) async -> ReadyProgram? {
        make(program, for: input)
    }

    /// Week 1 stops 3 reps short on big lifts and 2 on small ones; the weekly
    /// build takes it from there. Weights are found in the first workout.
    private static func prescription(_ lift: ReadyPrograms.Lift) -> Prescription {
        let exercise = Catalog.exercise(lift.exercise)
        var lift = lift
        if let percent = lift.percent {
            if exercise?.loadingType == .barbell {
                return Prescription(
                    slotKey: "", exerciseID: lift.exercise, sets: lift.sets,
                    reps: WireRange(min: lift.reps.min, max: lift.reps.max), target: .percentOfE1RM(percent),
                    restSeconds: lift.rest, amrapLast: true)
            }
            // What a gym with no bar gets instead goes by effort: its steps are too big for a percent.
            lift.reps = Bounds(min: 6, max: 10)
        }
        let rpe: Double = exercise?.mechanic == .compound ? 7 : 8
        return Prescription(
            slotKey: "", exerciseID: lift.exercise, sets: lift.sets,
            reps: WireRange(min: lift.reps.min, max: lift.reps.max), target: .rpe,
            rpe: WireRange(min: rpe, max: rpe), restSeconds: lift.rest)
    }

    /// How long a program can run: any length, or four weeks at a time for one by percent.
    public static func weekOptions(_ program: ReadyPrograms.Program) -> [Int] {
        program.isByPercent ? [4, 8] : BlockChoices.weekOptions
    }

    /// The length asked for, or the closest the program has.
    public static func weeks(_ asked: Int, of program: ReadyPrograms.Program) -> Int {
        program.isByPercent ? (asked <= 4 ? 4 : 8) : asked
    }

    /// Its deload weeks: the last, and every fourth for one by percent.
    public static func lighterWeeks(_ weeks: Int, of program: ReadyPrograms.Program) -> [Int] {
        program.isByPercent ? Array(stride(from: 4, through: weeks, by: 4)) : [weeks]
    }

    /// The days a program has to fall on: Saturday and Sunday for one built for the weekend.
    static func fixedDays(_ program: ReadyPrograms.Program) -> [Weekday]? {
        program.weekdays?.compactMap(Weekday.init(rawValue:)).sorted()
    }

    /// `count` of the lifter's days, spaced through their week. More days than
    /// they train, for someone on one day a week, start from the usual ones.
    public static func spread(_ count: Int, over weekdays: [Weekday]) -> [Weekday] {
        guard weekdays.count >= count else { return usualDays(count) }
        return (0..<count).map { weekdays[$0 * weekdays.count / count] }
    }

    /// The days to start from when the lifter gives only how many.
    public static func usualDays(_ count: Int) -> [Weekday] {
        switch count {
        case ...2: [.mon, .thu]
        case 3: [.mon, .wed, .fri]
        case 4: [.mon, .tue, .thu, .fri]
        case 5: [.mon, .tue, .wed, .fri, .sat]
        default: [.mon, .tue, .wed, .thu, .fri, .sat]
        }
    }

    /// Cuts a day to the lifter's time: sets of small lifts down to 2 each,
    /// then small lifts from the end, then sets of big lifts. Lifts for a
    /// muscle being brought up give sets last and are never removed.
    static func trimmed(_ day: ProgramDay, to minutes: Int?, keeping muscles: Set<String> = []) -> ProgramDay {
        guard let minutes, minutes > 0 else { return day }
        var day = day
        func isKept(_ slot: Prescription) -> Bool {
            !muscles.isDisjoint(with: Catalog.exercise(slot.exerciseID)?.primaryMuscles ?? [])
        }
        func isSmall(_ slot: Prescription) -> Bool {
            Catalog.exercise(slot.exerciseID)?.mechanic == .isolation && !isKept(slot)
        }
        while PlanText.minutes(day) > minutes {
            if let index = day.prescriptions.lastIndex(where: { isSmall($0) && $0.sets > 2 }) {
                day.prescriptions[index].sets -= 1
            } else if let index = day.prescriptions.lastIndex(where: isSmall) {
                day.prescriptions.remove(at: index)
            } else if let index = day.prescriptions.lastIndex(where: { $0.sets > 2 && !isKept($0) })
                ?? day.prescriptions.lastIndex(where: { $0.sets > 2 })
            {
                day.prescriptions[index].sets -= 1
            } else {
                break
            }
        }
        return day
    }

    // MARK: The library

    /// Every ready-made program, in the order the list shows them.
    public static var all: [ReadyPrograms.Program] { library.programs }

    /// Whether the ready-made program of that name is built on short rests, which it keeps.
    static func restsAreItsOwn(_ name: String) -> Bool {
        all.contains { program in
            program.name == name
                && program.versions.contains { $0.days.contains { $0.lifts.contains { $0.rest != nil } } }
        }
    }

    /// What a lift is there for; nil for one no program uses.
    public static func why(_ exerciseID: String) -> String? { library.lifts[exerciseID]?.why }

    /// Up to three lifts to do instead, best first, that the lifter can do and the day doesn't already have.
    public static func swaps(for exerciseID: String, in day: ProgramDay, input: Input) -> [CatalogExercise] {
        let taken = Set(day.prescriptions.map(\.exerciseID))
        let free = (library.lifts[exerciseID]?.swaps ?? []).filter { !taken.contains($0) && input.canDo($0) }
        return free.prefix(3).compactMap { Catalog.exercise($0) }
    }

    /// Reads the programs now, on a background task, so the first answer opens one at once.
    public static func warm() {
        Task.detached(priority: .utility) { _ = library.programs.count }
    }

    static let library = load()

    private static func load() -> ReadyPrograms {
        let log = Logger(subsystem: "app.topset.Topset", category: "programs")
        guard let url = Bundle.module.url(forResource: "programs", withExtension: "json") else {
            log.fault("programs.json is missing from the Store bundle")
            return ReadyPrograms(programs: [], lifts: [:])
        }
        do {
            return try JSONDecoder().decode(ReadyPrograms.self, from: Data(contentsOf: url))
        } catch {
            log.fault("programs.json did not decode: \(error.localizedDescription, privacy: .public)")
            Diagnostics.report(error, area: "programs")
            return ReadyPrograms(programs: [], lifts: [:])
        }
    }
}
