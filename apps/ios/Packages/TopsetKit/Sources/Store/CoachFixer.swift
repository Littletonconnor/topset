import Contracts
import Training

/// Finds the fix for each answer of the coach's read inside the running
/// program: lifts the gym has and no limit rules out, on the days that suit
/// them. Nil when nothing fits, so the read moves on to its next answer.
struct CoachFixer {
    let plan: ProgramSpec
    let fit: ReadyProgram.Input
    /// The program's slots, for spreading sets over the lifts it has.
    let slots: [ReviewSlot]
    /// Next week is already a lighter one, or there is none left to make lighter.
    let lighterSoon: Bool
    /// When to be in bed, for sleep that is short.
    var bedtime: Bedtime?
    /// This week's days with leg sets to take off.
    var legDays: [ProgramDay] = []

    /// The effort that builds muscle: 1–2 reps left.
    static let effort = WireRange(min: 8, max: 9)
    /// The rest a big lift needs between sets, in seconds.
    static let fullRest = 180
    /// Short by this many sets or more, a muscle gets a lift of its own rather than sets on tired ones.
    static let newLiftSets = 3
    /// A day this full gets no more lifts.
    static let mostLifts = 8

    /// Lifts that round out each muscle beside the usual ones, best first.
    static let extras: [MuscleGroup: [String]] = [
        .chest: ["incline-dumbbell-bench-press", "pec-deck", "machine-chest-press"],
        .back: ["lat-pulldown", "seated-cable-row", "chest-supported-dumbbell-row"],
        .shoulders: ["cable-lateral-raise", "reverse-pec-deck"],
        .quads: ["leg-press", "leg-extension", "bulgarian-split-squat"],
        .hamstrings: ["seated-leg-curl", "romanian-deadlift"],
        .glutes: ["barbell-hip-thrust", "hip-abduction-machine"],
        .arms: ["incline-dumbbell-curl", "overhead-cable-triceps-extension", "cable-curl"],
        .calves: ["standing-calf-raise"],
        .core: ["cable-crunch"],
    ]

    func fix(for answer: CoachAnswer) -> CoachFix? {
        switch answer.kind {
        case .limit, .newLift: swap(answer)
        case .missed: answer.muscle.flatMap(bringIn)
        case .gap: answer.job.flatMap(fill)
        case .losingWeight: CoachFix(.gainWeight)
        case .stoppingEarly: answer.group.flatMap(pushHarder)
        case .shortRest: answer.exerciseId.flatMap(restLonger)
        case .shortSleep: bedtime.map { CoachFix(.sleepEarlier($0)) }
        case .moreCardio: fewerLegSets
        case .tired: lighterSoon ? nil : CoachFix(.lighterWeek)
        case .moreSets: moreSets(answer)
        }
    }

    // MARK: Another lift

    /// The same job done by another lift, wherever the program has this one.
    private func swap(_ answer: CoachAnswer) -> CoachFix? {
        guard let id = answer.exerciseId, let new = standIn(for: id) else { return nil }
        return swap(held { $0.exerciseID == id }, for: new)
    }

    /// These slots of one lift, given to a new one.
    func swap(_ used: [Prescription], for new: CatalogExercise) -> CoachFix? {
        guard let id = used.first?.exerciseID, let old = Catalog.exercise(id) else { return nil }
        // A small lift in a big one's place: more reps, less rest.
        let smaller = old.mechanic == .compound && new.mechanic == .isolation
        var fix = CoachFix(.swap(to: new.id))
        fix.replaced = id
        fix.changes = used.map { slot in
            // The old lift's weight says nothing about the new one: the first workout finds it.
            var patch = PrescriptionPatch(target: slot.reps == nil ? nil : .rpe)
            patch.stepLb = .some(nil)
            if slot.rpe == nil { patch.rpe = .some(Self.effort) }
            if smaller {
                patch.scheme = .straight
                patch.reps = .some(Self.smallReps)
                patch.restSeconds = .some(nil)
            }
            return .swapExercise(slotKey: slot.slotKey, exerciseID: new.id, with: patch)
        }
        fix.days = days(of: used)
        return fix
    }

    private static let smallReps = WireRange(min: 10, max: 15)
    private static let bigReps = WireRange(min: 8, max: 12)

    /// The first lift that does this one's job and isn't in the program: the
    /// hand-picked swaps, then the catalog's closest.
    private func standIn(for id: String) -> CatalogExercise? {
        let picked = (ReadyProgram.library.lifts[id]?.swaps ?? []).filter(isFree).compactMap { Catalog.exercise($0) }
        if let first = picked.first { return first }
        let near = SwapFit(equipment: Array(fit.kit), avoidPatterns: Array(fit.avoid))
        let others = Catalog.alternatives(to: id, limit: 40, fit: near).filter { isFree($0.id) }
        // A lift a ready-made program uses is one the lifter can find and learn.
        return others.first { ReadyProgram.library.lifts[$0.id] != nil } ?? others.first
    }

    func isFree(_ id: String) -> Bool {
        fit.canDo(id) && !plan.days.contains { $0.prescriptions.contains { $0.exerciseID == id } }
    }

    // MARK: A lift added

    /// A lift for a muscle the program doesn't train directly, on up to two of its days.
    private func bringIn(_ muscle: Muscle) -> CoachFix? {
        guard let group = muscle.group, let lead = ReadyPrograms.focusLifts[muscle],
            let id = ([lead] + (ReadyProgram.library.lifts[lead]?.swaps ?? [])).first(where: isFree)
        else { return nil }
        return add(id, sets: 3, group: group, dayCount: 2)
    }

    /// Enough sets missing for a lift of their own go to a new one; fewer, or
    /// with nothing new to add, spread over the lifts already there.
    private func moreSets(_ answer: CoachAnswer) -> CoachFix? {
        guard let group = answer.group, let from = answer.from, let to = answer.to else { return nil }
        let wanted = Swift.max(1, Int((to - from).rounded()))
        if wanted >= Self.newLiftSets, let id = (Self.extras[group] ?? []).first(where: isFree),
            let fix = add(id, sets: wanted, group: group, dayCount: 1)
        {
            return fix
        }
        let changes = CheckInSignals.edits(slots, group: group, change: wanted).map(BlockCheckIn.op)
        guard !changes.isEmpty, let after = Diagnostics.attempt({ try plan.applying(changes) }) else { return nil }
        let count = { (spec: ProgramSpec) in spec.days.reduce(0) { $0 + PlanText.sets(in: $1) } }
        var fix = CoachFix(.addSets(count(after) - count(plan)))
        fix.changes = changes
        let changed = zip(plan.days, after.days).filter { $0 != $1 }
        fix.days = changed.map { CoachFix.Day(name: $0.0.name, weekday: $0.0.weekday) }
        fix.minutes = changed.map { Self.minutes($0.1) - Self.minutes($0.0) }.max() ?? 0
        return fix
    }

    func add(_ id: String, sets: Int, group: MuscleGroup, dayCount: Int) -> CoachFix? {
        let isBig = Catalog.exercise(id)?.mechanic == .compound
        let lift = Prescription(
            slotKey: "", exerciseID: id, sets: sets, reps: isBig ? Self.bigReps : Self.smallReps, target: .rpe,
            rpe: Self.effort)
        let days = home(for: group).prefix(dayCount)
        guard let first = days.first else { return nil }
        var fix = CoachFix(.addLift(lift))
        fix.changes = days.map {
            .addExercise(dayKey: $0.dayKey, afterSlotKey: $0.prescriptions.last?.slotKey, prescription: lift)
        }
        // In the week's order, whichever suited the lift best.
        fix.days = plan.days.filter { day in days.contains { $0.dayKey == day.dayKey } }
            .map { CoachFix.Day(name: $0.name, weekday: $0.weekday) }
        var longer = first
        longer.prescriptions.append(lift)
        fix.minutes = Self.minutes(longer) - Self.minutes(first)
        return fix
    }

    /// The days a lift for this muscle suits, best first: ones that train the
    /// same half of the body, then with the fewest sets for the muscle, then the fewest lifts.
    private func home(for group: MuscleGroup) -> [ProgramDay] {
        let ranked = plan.days.enumerated().filter { $0.element.prescriptions.count < Self.mostLifts }.map { item in
            let groups = item.element.prescriptions.compactMap { Self.group(of: $0.exerciseID) }
            let near = group == .core || groups.contains { Self.legs.contains($0) == Self.legs.contains(group) }
            let own = PlanVolume.weekly([item.element]) { Catalog.exercise($0)?.input }.first { $0.group == group }
            let rank = [near ? 0 : 1, own?.sets ?? 0, Double(item.element.prescriptions.count), Double(item.offset)]
            return (day: item.element, rank: rank)
        }
        return ranked.sorted { $0.rank.lexicographicallyPrecedes($1.rank) }.map(\.day)
    }

    private static let legs: Set<MuscleGroup> = [.quads, .hamstrings, .glutes, .calves]

    // MARK: The same lifts, done better

    private func pushHarder(_ group: MuscleGroup) -> CoachFix? {
        let easy = held { slot in
            Self.group(of: slot.exerciseID) == group && (slot.rpe?.max ?? 0) < Self.effort.min
        }
        guard !easy.isEmpty else { return nil }
        var fix = CoachFix(.pushHarder)
        fix.changes = easy.map {
            .updatePrescription(slotKey: $0.slotKey, set: PrescriptionPatch(rpe: .some(Self.effort)))
        }
        fix.days = days(of: easy)
        return fix
    }

    /// The program's own rest goes up where it is shorter; where it isn't, the answer is advice.
    private func restLonger(_ id: String) -> CoachFix? {
        let short = held { slot in
            let rest = slot.restSeconds ?? Catalog.defaultRest(id)
            return slot.exerciseID == id && slot.superset == nil && rest < Self.fullRest
        }
        var fix = CoachFix(.restLonger(Self.fullRest))
        fix.changes = short.map {
            .updatePrescription(slotKey: $0.slotKey, set: PrescriptionPatch(restSeconds: .some(Self.fullRest)))
        }
        fix.days = days(of: short)
        return fix
    }
}

// MARK: This week only, and reading the program

extension CoachFixer {
    private var fewerLegSets: CoachFix? {
        guard !legDays.isEmpty else { return nil }
        var fix = CoachFix(.fewerLegSets(LegsAfterRun.sets))
        fix.days = legDays.map { CoachFix.Day(name: $0.name, weekday: $0.weekday) }
        return fix
    }

    func held(_ matches: (Prescription) -> Bool) -> [Prescription] {
        plan.days.flatMap(\.prescriptions).filter(matches)
    }

    private func days(of slots: [Prescription]) -> [CoachFix.Day] {
        let keys = Set(slots.map(\.slotKey))
        return plan.days.filter { day in day.prescriptions.contains { keys.contains($0.slotKey) } }
            .map { CoachFix.Day(name: $0.name, weekday: $0.weekday) }
    }

    static func group(of id: String) -> MuscleGroup? {
        Catalog.exercise(id)?.primaryMuscles.lazy.compactMap { Muscle(rawValue: $0)?.group }.first
    }

    private static func minutes(_ day: ProgramDay) -> Int {
        PlanText.minutes(day)
    }
}
