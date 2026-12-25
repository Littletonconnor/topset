// One week of a ramping program, ported from packages/training/src/rampPlan.ts:
// each slot's sets and RPE range from the written program, the week, and what
// was logged in the run's earlier weeks. Shared fixture: block-ramp.json.

extension BlockRamp {
    /// Fractional sets per muscle per week a ramp stops adding at.
    public static let weeklyCap = 20.0

    public struct Prescription: Codable, Hashable, Sendable {
        public var slotKey: String
        public var exerciseId: String
        public var sets: Int
        public var reps: Bounds?
        public var rpe: Bounds?
        /// A lift written as a percent of the lifter's max: its heaviest week.
        public var pct: Double?
        public var amrapLast: Bool

        public init(
            slotKey: String, exerciseId: String, sets: Int, reps: Bounds?, rpe: Bounds?, pct: Double? = nil,
            amrapLast: Bool = false
        ) {
            self.pct = pct
            self.amrapLast = amrapLast
            self.slotKey = slotKey
            self.exerciseId = exerciseId
            self.sets = sets
            self.reps = reps
            self.rpe = rpe
        }

        public init(from decoder: any Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            self.init(
                slotKey: try values.decode(String.self, forKey: .slotKey),
                exerciseId: try values.decode(String.self, forKey: .exerciseId),
                sets: try values.decode(Int.self, forKey: .sets),
                reps: try values.decodeIfPresent(Bounds.self, forKey: .reps),
                rpe: try values.decodeIfPresent(Bounds.self, forKey: .rpe),
                pct: try values.decodeIfPresent(Double.self, forKey: .pct),
                amrapLast: try values.decodeIfPresent(Bool.self, forKey: .amrapLast) ?? false)
        }
    }

    public struct Exercise: Codable, Hashable, Sendable {
        public var mechanic: Mechanic
        public var loadingType: LoadingType
        public var primaryMuscles: [String]
        public var secondaryMuscles: [String]

        public init(mechanic: Mechanic, loadingType: LoadingType, primaryMuscles: [String], secondaryMuscles: [String])
        {
            self.mechanic = mechanic
            self.loadingType = loadingType
            self.primaryMuscles = primaryMuscles
            self.secondaryMuscles = secondaryMuscles
        }
    }

    public struct Ramped: Codable, Hashable, Sendable {
        public var sets: Int
        public var rpe: Bounds?
        /// The week's percent and reps, for a lift written as one.
        public var percent: PercentSlot?

        public init(sets: Int, rpe: Bounds?, percent: PercentSlot? = nil) {
            self.percent = percent
            self.sets = sets
            self.rpe = rpe
        }
    }

    /// What a week of the program reads: its slots, the week, each exercise, and the sets logged by week and slot.
    public struct PlanInput: Sendable {
        public var prescriptions: [Prescription]
        public var at: Week
        public var exercise: @Sendable (String) -> Exercise?
        public var logged: @Sendable (Int, String) -> [SetInput]?

        public init(
            prescriptions: [Prescription], at: Week, exercise: @escaping @Sendable (String) -> Exercise?,
            logged: @escaping @Sendable (Int, String) -> [SetInput]?
        ) {
            self.prescriptions = prescriptions
            self.at = at
            self.exercise = exercise
            self.logged = logged
        }
    }

    /// Each slot's sets and RPE range in the week `input.at`, by slot key.
    public static func plan(_ input: PlanInput) -> [String: Ramped] {
        plan(input, met: metWeeks(input))
    }

    /// The same, from the slots already judged met in each earlier week of
    /// the run, oldest first: the app judges a workout's slots as it
    /// finishes, so a day starts without reading old sets.
    public static func plan(_ input: PlanInput, met: [[String]]) -> [String: Ramped] {
        let slots = input.prescriptions.compactMap { slot -> Slot? in
            guard let lift = input.exercise(slot.exerciseId) else { return nil }
            return Slot(
                slotKey: slot.slotKey, sets: slot.sets, primary: lift.primaryMuscles, secondary: lift.secondaryMuscles,
                fixed: slot.pct != nil)
        }
        let extra = sets(slots: slots, met: met, cap: weeklyCap)
        var plan: [String: Ramped] = [:]
        for slot in input.prescriptions {
            plan[slot.slotKey] = Ramped(
                sets: slot.sets + extra[slot.slotKey, default: 0],
                rpe: rpe(of: slot, input: input, week: input.at.week),
                percent: percent(of: slot, input: input, week: input.at.week))
        }
        return plan
    }

    static func percent(of slot: Prescription, input: PlanInput, week: Int) -> PercentSlot? {
        slot.pct.map { pct in
            var at = input.at
            at.week = week
            return PercentSlot(pct: pct, reps: slot.reps, amrapLast: slot.amrapLast).week(at)
        }
    }

    /// A percent sets how hard the week is, so its effort stays as written.
    static func rpe(of slot: Prescription, input: PlanInput, week: Int) -> Bounds? {
        guard let written = slot.rpe, slot.pct == nil, let lift = input.exercise(slot.exerciseId) else {
            return slot.rpe
        }
        var at = input.at
        at.week = week
        return rpe(written, lift: Lift(mechanic: lift.mechanic, loadingType: lift.loadingType), at: at)
    }

    static func metWeeks(_ input: PlanInput) -> [[String]] {
        guard let run = run(of: input.at) else { return [] }
        return (input.at.week - run.index..<input.at.week).map { week in
            input.prescriptions.compactMap { slot in
                let reps = percent(of: slot, input: input, week: week)?.reps ?? slot.reps
                guard let sets = input.logged(week, slot.slotKey),
                    met(reps: reps, rpe: rpe(of: slot, input: input, week: week), sets: sets)
                else { return nil }
                return slot.slotKey
            }
        }
    }
}
