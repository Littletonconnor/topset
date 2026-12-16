import Contracts
import Foundation
import Training

/// Build it for me: a complete program from the lifter's goal, experience,
/// days, session length and gym, by Topset's own rules and no AI. Full body
/// for 1–3 days, upper/lower for 4, upper/lower and a full-body day for 5,
/// push/pull/legs for 6 or 7. Each slot takes the first exercise the gym can
/// load from a short list that favours long muscle lengths; sets per muscle
/// start the block by experience; a day too long for the session drops
/// isolation sets, then isolation lifts. Five weeks that build, then a
/// deload. The lifter reviews it like any draft.
public enum ProgramBuilder {
    public struct Input: Sendable {
        public var goal: Goal
        public var experience: Experience
        public var weekdays: [Weekday]
        /// Minutes a session may take; nil for no limit.
        public var sessionMinutes: Int?
        public var equipment: Set<GymEquipment>
        /// Rest between sets, compound and isolation, from Settings.
        public var rest: (compound: Int, isolation: Int)
        /// Muscles to bring up: first in their sessions, more sets a week.
        public var focus: Set<BlockChoices.Focus> = []
        /// Weeks in the block, the last one a deload.
        public var weeks = BlockChoices.defaultWeeks
        /// Exercises the lifter already logs, picked first where they fit a slot.
        public var familiar: Set<String> = []

        public init(
            goal: Goal, experience: Experience, weekdays: [Weekday], sessionMinutes: Int?,
            equipment: Set<GymEquipment>, rest: (compound: Int, isolation: Int) = (150, 90)
        ) {
            self.goal = goal
            self.experience = experience
            self.weekdays = weekdays
            self.sessionMinutes = sessionMinutes
            self.equipment = equipment
            self.rest = rest
        }
    }

    struct Template {
        let name: String
        let roles: [Role]
    }

    /// Weeks of building before the deload week, unless the lifter picks a length.
    public static let buildWeeks = BlockChoices.defaultWeeks - 1
    /// At most this many working sets of one exercise, one more for a muscle being brought up.
    static let maxSets = 5
    static let minSets = 2

    /// Every exercise a slot can hold, to ask which ones the lifter already logs.
    public static var candidateIDs: Set<String> { Set(Role.allCases.flatMap(\.candidates)) }

    /// The program, or nil when no training day was picked.
    public static func build(_ input: Input) -> ProgramSpec? {
        let weekdays = Array(input.weekdays.sorted().prefix(6))
        guard !weekdays.isEmpty else { return nil }
        let split = templates(days: weekdays.count)
        var days: [ProgramDay] = []
        let sets = setsPerSlot(split, experience: input.experience, focus: input.focus)
        for (template, weekday) in zip(split, weekdays) {
            var slots: [(Role, CatalogExercise)] = []
            for role in template.roles {
                guard let exercise = pick(role, equipment: input.equipment, familiar: input.familiar),
                    !slots.contains(where: { $0.1.id == exercise.id })
                else { continue }
                slots.append((role, exercise))
            }
            // A muscle to bring up goes first in its sessions, so it is trained
            // fresh and never the one a short session cuts.
            let first = slots.filter { input.focus.contains(focus: $0.0) }
            let rest = slots.filter { !input.focus.contains(focus: $0.0) }
            let prescriptions = (first + rest).map { role, exercise in
                prescription(exercise, role: role, sets: sets[role.muscle] ?? 3, input: input)
            }
            let day = ProgramDay(dayKey: "", name: template.name, weekday: weekday, prescriptions: prescriptions)
            days.append(fit(day, minutes: input.sessionMinutes, keeping: first.count))
        }
        let weeks = min(8, max(4, input.weeks))
        return ProgramSpec(
            name: splitName(weekdays.count), goal: input.goal.rawValue, weeks: weeks,
            deload: PlanDeload(weeks: [weeks]), ramp: true, progression: .double(),
            focus: BlockChoices.Focus.allCases.filter(input.focus.contains).map(\.rawValue),
            days: PlanKeys.assigningKeys(days))
    }

    /// Weekly sets each muscle starts the block with: 8 for a new lifter,
    /// 10 intermediate, 12 advanced, 2 fewer for muscles the big lifts
    /// already work. Shared out across the slots that train it, 2–5 a slot.
    static func setsPerSlot(
        _ split: [Template], experience: Experience, focus: Set<BlockChoices.Focus> = []
    ) -> [String: Int] {
        let weekly: Int =
            switch experience {
            case .new: 8
            case .intermediate: 10
            case .advanced: 12
            }
        var slots: [String: Int] = [:]
        var small: [String: Bool] = [:]
        for role in split.flatMap(\.roles) {
            slots[role.muscle, default: 0] += 1
            small[role.muscle] = role.isSmall
        }
        var sets: [String: Int] = [:]
        for (muscle, count) in slots {
            let isFocus = focus.contains { $0.rawValue == muscle }
            let target = weekly - (small[muscle] == true ? 2 : 0) + (isFocus ? BlockChoices.focusSets : 0)
            let per = Int((Double(target) / Double(count)).rounded(.up))
            sets[muscle] = min(isFocus ? maxSets + 1 : maxSets, max(minSets, per))
        }
        return sets
    }

    /// The first candidate the gym can load, one the lifter already logs before the rest.
    static func pick(_ role: Role, equipment: Set<GymEquipment>, familiar: Set<String> = []) -> CatalogExercise? {
        let loadable = role.candidates.compactMap { Catalog.exercise($0) }.filter { canLoad($0, with: equipment) }
        return loadable.first { familiar.contains($0.id) } ?? loadable.first
    }

    /// Every piece of equipment the exercise needs is in the gym.
    static func canLoad(_ exercise: CatalogExercise, with equipment: Set<GymEquipment>) -> Bool {
        missingEquipment(exercise, with: equipment).isEmpty
    }

    /// What the exercise needs that the gym lacks, as the catalog names it: ["cable"].
    static func missingEquipment(_ exercise: CatalogExercise, with equipment: Set<GymEquipment>) -> [String] {
        exercise.equipment.filter { need in
            !has(need, in: equipment)
        }
    }

    private static func has(_ need: String, in equipment: Set<GymEquipment>) -> Bool {
        switch need {
        case "bodyweight", "box": true
        case "incline_bench": equipment.contains(.bench)
        case "rope_attachment": equipment.contains(.cable)
        case "plate_loaded_machine": equipment.contains(.machine)
        default: GymEquipment(rawValue: need).map(equipment.contains) ?? false
        }
    }

    /// Reps by kind of lift: barbell compounds 6–10 (4–6 for strength), other
    /// compounds 8–12, isolation 10–15, raises and calves 12–20. Week 1 sits
    /// 3 reps from failure on compounds and 2 on isolation; the weekly build
    /// takes it from there. Loads are left to the lift's calibration.
    static func prescription(_ exercise: CatalogExercise, role: Role, sets: Int, input: Input) -> Prescription {
        let compound = exercise.mechanic == .compound
        let reps: (Double, Double) =
            if [Role.lateralRaise, .rearDelt, .calves].contains(role) {
                (12, 20)
            } else if !compound {
                (10, 15)
            } else if exercise.loadingType == .barbell {
                input.goal == .strength ? (4, 6) : (6, 10)
            } else {
                (8, 12)
            }
        let rpe: Double = compound ? 7 : 8
        return Prescription(
            slotKey: "", exerciseID: exercise.id, sets: sets, reps: WireRange(min: reps.0, max: reps.1),
            target: .rpe, rpe: WireRange(min: rpe, max: rpe),
            restSeconds: compound ? input.rest.compound : input.rest.isolation)
    }

    /// Cuts a day to fit the session: isolation sets first, down to 2 each,
    /// then isolation lifts from the end, then compound sets. The first
    /// `keeping` lifts train a muscle the lifter is bringing up: they keep
    /// their sets until nothing else is left to cut, and are never removed.
    static func fit(_ day: ProgramDay, minutes: Int?, keeping: Int = 0) -> ProgramDay {
        guard let minutes, minutes > 0 else { return day }
        var day = day
        func isolation(_ slot: Prescription) -> Bool { Catalog.exercise(slot.exerciseID)?.mechanic == .isolation }
        // The last index among the slots after the first `keeping`, the muscles being brought up.
        func last(_ test: (Prescription) -> Bool) -> Int? {
            day.prescriptions.indices.last { $0 >= keeping && test(day.prescriptions[$0]) }
        }
        while PlanText.minutes(day) > minutes {
            if let index = last({ isolation($0) && $0.sets > minSets }) {
                day.prescriptions[index].sets -= 1
            } else if let index = last(isolation) {
                day.prescriptions.remove(at: index)
            } else if let index = last({ $0.sets > minSets }) {
                day.prescriptions[index].sets -= 1
            } else if let index = day.prescriptions.lastIndex(where: { $0.sets > minSets }) {
                // Only when nothing else is left: a focus slot gives a set so the day still fits.
                day.prescriptions[index].sets -= 1
            } else {
                break
            }
        }
        return day
    }
}

extension Set where Element == BlockChoices.Focus {
    /// Whether a slot trains one of these muscles.
    func contains(focus role: ProgramBuilder.Role) -> Bool { contains { $0.rawValue == role.muscle } }
}

extension ProgramBuilder.Input {
    /// The lifter's profile, then this block's choices on top: goal, muscles
    /// to bring up, days, session, length, and the lifts they already log
    /// when they keep their main lifts.
    public init(athlete: Athlete?, block: BlockChoices, familiar: Set<String>) {
        self.init(athlete: athlete)
        goal = block.goal
        if !block.weekdays.isEmpty { weekdays = block.weekdays }
        sessionMinutes = block.sessionMinutes
        focus = Set(block.focus)
        weeks = block.weeks
        self.familiar = block.exercises == .keep ? familiar : []
    }

    /// The lifter's own answers from setup and Settings: goal, experience,
    /// training days, session length, default gym and rest times. Four days
    /// and a full gym when setup left them out.
    public init(athlete: Athlete?) {
        let days = athlete?.trainingDays ?? []
        self.init(
            goal: athlete?.goal ?? .general,
            experience: athlete?.experience ?? .intermediate,
            weekdays: days.isEmpty ? BlockChoices.defaultWeekdays : days,
            sessionMinutes: athlete?.sessionMinutes,
            equipment: athlete?.defaultGym?.equipment ?? Set(GymEquipment.allCases),
            rest: (
                athlete?.preferences?.restCompoundSeconds ?? 150, athlete?.preferences?.restAccessorySeconds ?? 90
            ))
    }
}
