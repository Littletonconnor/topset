import Contracts
import Foundation
import Training
import os

/// A ready-made program fitted to one lifter: their days, their gym, their
/// limits and their time. The programs are written by hand in
/// packages/catalog/programs.json; `ReadyPrograms` picks one and swaps what
/// the gym lacks. Five weeks that build, then a deload. Nothing here needs an AI.
public struct ReadyProgram: Hashable, Sendable {
    /// What fitting reads about the lifter.
    public struct Input: Sendable {
        public var experience: Experience
        /// Nil when they never gave a birth year.
        public var age: Int?
        /// The days they train, in order.
        public var weekdays: [Weekday]
        /// Minutes a workout may take; nil for no limit.
        public var sessionMinutes: Int?
        /// The default gym's name; nil when none is set up.
        public var gymName: String?
        /// The equipment ids the gym has, as `Gym.kit` lists them.
        public var kit: Set<String>
        /// Movement patterns the lifter's limits rule out: "vertical_push" for a sore shoulder.
        public var avoid: Set<String>
        /// Up to two muscles to bring up, when the lifter asks for them.
        public var focus: [BlockChoices.Focus] = []
        /// How long the block runs, its last week a deload.
        public var weeks = BlockChoices.defaultWeeks

        public init(
            experience: Experience, weekdays: [Weekday], sessionMinutes: Int? = nil, gymName: String? = nil,
            kit: Set<String> = Gym.commercialKit, avoid: Set<String> = []
        ) {
            self.experience = experience
            self.weekdays = weekdays.sorted()
            self.sessionMinutes = sessionMinutes
            self.gymName = gymName
            self.kit = kit
            self.avoid = avoid
        }

        /// The lifter's own answers from setup and Settings, and a full gym when they set none up.
        public init(athlete: Athlete?) {
            let gym = athlete?.defaultGym
            self.init(
                experience: athlete?.experience ?? .intermediate, weekdays: athlete?.trainingDays ?? [],
                sessionMinutes: athlete?.sessionMinutes, gymName: gym?.name,
                kit: gym?.kit ?? Gym.commercialKit,
                avoid: Set(Swaps.avoidedPatterns((athlete?.limits ?? []).map { ($0.area, $0.note) })))
            age = athlete?.birthYear.map { Calendar.current.component(.year, from: .now) - $0 }
        }

        /// The gym can load it and no limit rules it out.
        func canDo(_ id: String) -> Bool {
            guard let exercise = Catalog.exercise(id) else { return false }
            return GymGear.missing(exercise.equipment, owned: kit).isEmpty
                && !(exercise.movementPattern.map(avoid.contains) ?? false)
        }

        var lifter: ReadyPrograms.Lifter {
            ReadyPrograms.Lifter(
                experience: experience, exercise: { Catalog.exercise($0)?.input }, canDo: { canDo($0) })
        }
    }

    /// The most days a week a program is planned over.
    static let maxDays = 6

    public let program: ReadyPrograms.Program
    public let plan: ProgramSpec

    /// The one program for the lifter's answers.
    public static func make(_ want: ReadyPrograms.Want, for input: Input) -> ReadyProgram? {
        library.pick(want, days: input.weekdays.count, experience: input.experience).flatMap { make($0, for: input) }
    }

    /// The program an answer names for a lifter past their first year.
    public static func asked(_ want: ReadyPrograms.Want) -> ReadyPrograms.Program? {
        library.pick(want, days: maxDays, experience: .intermediate)
    }

    /// `program` fitted to the lifter, or nil when they have no days or nothing fits.
    public static func make(_ program: ReadyPrograms.Program, for input: Input) -> ReadyProgram? {
        guard !input.weekdays.isEmpty else { return nil }
        let fitted = library.week(program, days: min(maxDays, input.weekdays.count), for: input.lifter)
        let muscles = input.focus.flatMap(\.muscles)
        let week = library.focused(fitted, on: muscles, goal: program.goal, for: input.lifter)
        guard !week.isEmpty else { return nil }
        let weekdays = spread(week.count, over: input.weekdays)
        let days = zip(week, weekdays).map { day, weekday in
            let planned = ProgramDay(
                dayKey: "", name: day.name, weekday: weekday, prescriptions: day.lifts.map(prescription))
            return trimmed(planned, to: input.sessionMinutes, keeping: Set(muscles.map(\.rawValue)))
        }
        let plan = ProgramSpec(
            name: program.name, goal: program.goal.rawValue, weeks: input.weeks,
            deload: PlanDeload(weeks: [input.weeks]), ramp: true, progression: .double(),
            focus: input.focus.compactMap(\.muscles.first?.rawValue), days: PlanKeys.assigningKeys(days))
        return ReadyProgram(program: program, plan: plan)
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
        let rpe: Double = Catalog.exercise(lift.exercise)?.mechanic == .compound ? 7 : 8
        return Prescription(
            slotKey: "", exerciseID: lift.exercise, sets: lift.sets,
            reps: WireRange(min: lift.reps.min, max: lift.reps.max), target: .rpe,
            rpe: WireRange(min: rpe, max: rpe), restSeconds: lift.rest)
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
