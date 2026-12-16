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

    /// Weeks of building before the deload week.
    public static let buildWeeks = 5
    /// At most this many working sets of one exercise.
    static let maxSets = 5
    static let minSets = 2

    /// The program, or nil when no training day was picked.
    public static func build(_ input: Input) -> ProgramSpec? {
        let weekdays = Array(input.weekdays.sorted().prefix(6))
        guard !weekdays.isEmpty else { return nil }
        let split = templates(days: weekdays.count)
        var days: [ProgramDay] = []
        let sets = setsPerSlot(split, experience: input.experience)
        for (template, weekday) in zip(split, weekdays) {
            var slots: [(Role, CatalogExercise)] = []
            for role in template.roles {
                guard let exercise = pick(role, equipment: input.equipment),
                    !slots.contains(where: { $0.1.id == exercise.id })
                else { continue }
                slots.append((role, exercise))
            }
            let prescriptions = slots.map { role, exercise in
                prescription(exercise, role: role, sets: sets[role.muscle] ?? 3, input: input)
            }
            let day = ProgramDay(dayKey: "", name: template.name, weekday: weekday, prescriptions: prescriptions)
            days.append(fit(day, minutes: input.sessionMinutes))
        }
        return ProgramSpec(
            name: splitName(weekdays.count), goal: input.goal.rawValue, weeks: buildWeeks + 1,
            deload: PlanDeload(weeks: [buildWeeks + 1]), ramp: true, progression: .double(),
            days: PlanKeys.assigningKeys(days))
    }

    /// Weekly sets each muscle starts the block with: 8 for a new lifter,
    /// 10 intermediate, 12 advanced, 2 fewer for muscles the big lifts
    /// already work. Shared out across the slots that train it, 2–5 a slot.
    static func setsPerSlot(_ split: [Template], experience: Experience) -> [String: Int] {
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
            let target = weekly - (small[muscle] == true ? 2 : 0)
            let per = Int((Double(target) / Double(count)).rounded(.up))
            sets[muscle] = min(maxSets, max(minSets, per))
        }
        return sets
    }

    /// The first candidate the gym can load.
    static func pick(_ role: Role, equipment: Set<GymEquipment>) -> CatalogExercise? {
        role.candidates.lazy.compactMap { Catalog.exercise($0) }.first { canLoad($0, with: equipment) }
    }

    /// Every piece of equipment the exercise needs is in the gym.
    static func canLoad(_ exercise: CatalogExercise, with equipment: Set<GymEquipment>) -> Bool {
        exercise.equipment.allSatisfy { need in
            switch need {
            case "bodyweight", "box": true
            case "incline_bench": equipment.contains(.bench)
            case "rope_attachment": equipment.contains(.cable)
            case "plate_loaded_machine": equipment.contains(.machine)
            default: GymEquipment(rawValue: need).map(equipment.contains) ?? false
            }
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
    /// then isolation lifts from the end. Compound lifts stay.
    static func fit(_ day: ProgramDay, minutes: Int?) -> ProgramDay {
        guard let minutes, minutes > 0 else { return day }
        var day = day
        func isolation(_ slot: Prescription) -> Bool { Catalog.exercise(slot.exerciseID)?.mechanic == .isolation }
        while PlanText.minutes(day) > minutes {
            if let index = day.prescriptions.lastIndex(where: { isolation($0) && $0.sets > minSets }) {
                day.prescriptions[index].sets -= 1
            } else if let index = day.prescriptions.lastIndex(where: isolation) {
                day.prescriptions.remove(at: index)
            } else if let index = day.prescriptions.lastIndex(where: { $0.sets > minSets }) {
                day.prescriptions[index].sets -= 1
            } else {
                break
            }
        }
        return day
    }
}

extension ProgramBuilder.Input {
    /// The lifter's own answers from setup and Settings: goal, experience,
    /// training days, session length, default gym and rest times. Four days
    /// and a full gym when setup left them out.
    public init(athlete: Athlete?) {
        let days = athlete?.trainingDays ?? []
        self.init(
            goal: athlete?.goal ?? .general,
            experience: athlete?.experience ?? .intermediate,
            weekdays: days.isEmpty ? [.mon, .wed, .thu, .sat] : days,
            sessionMinutes: athlete?.sessionMinutes,
            equipment: athlete?.defaultGym?.equipment ?? Set(GymEquipment.allCases),
            rest: (
                athlete?.preferences?.restCompoundSeconds ?? 150, athlete?.preferences?.restAccessorySeconds ?? 90
            ))
    }
}
