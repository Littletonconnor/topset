// Works out the next block, ported from blockReview() in
// packages/training/src/blockReview.ts; both run block-review.json.

public struct BlockReviewInput: Decodable, Hashable, Sendable {
    public struct Finished: Decodable, Hashable, Sendable {
        public var purpose: BlockPurpose
        /// The block's first day.
        public var start: String

        public init(purpose: BlockPurpose, start: String) {
            self.purpose = purpose
            self.start = start
        }
    }

    public var goal: TrainingGoal
    public var experience: Experience
    public var finished: Finished
    /// The lifter's block length in weeks, for every block but a test.
    public var weeks: Int
    public var slots: [ReviewSlot]
    /// Weekly hard sets per group, half sets for helpers; a group left out counts its primary slots' sets.
    public var weeklySets: [MuscleGroup: Double]

    public init(
        goal: TrainingGoal, experience: Experience, finished: Finished, weeks: Int, slots: [ReviewSlot],
        weeklySets: [MuscleGroup: Double]
    ) {
        self.goal = goal
        self.experience = experience
        self.finished = finished
        self.weeks = weeks
        self.slots = slots
        self.weeklySets = weeklySets
    }

    private enum Keys: String, CodingKey { case goal, experience, finished, weeks, slots, weeklySets }

    public init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: Keys.self)
        goal = try box.decode(TrainingGoal.self, forKey: .goal)
        experience = try box.decode(Experience.self, forKey: .experience)
        finished = try box.decode(Finished.self, forKey: .finished)
        weeks = try box.decode(Int.self, forKey: .weeks)
        slots = try box.decode([ReviewSlot].self, forKey: .slots)
        let raw = try box.decode([String: Double].self, forKey: .weeklySets)
        weeklySets = Dictionary(
            uniqueKeysWithValues: raw.compactMap { key, value in
                MuscleGroup(rawValue: key).map { ($0, value) }
            })
    }
}

extension NextBlock {
    private static let names: [MuscleGroup: String] = [
        .chest: "Chest", .back: "Back", .shoulders: "Shoulders", .quads: "Quads", .hamstrings: "Hamstrings",
        .glutes: "Glutes", .arms: "Arms", .calves: "Calves", .core: "Core",
    ]

    private static func span(_ range: Bounds) -> String {
        let (low, high) = (Int(range.min), Int(range.max))
        return low == high ? "\(low)" : "\(low)–\(high)"
    }

    /// The neighbouring rep range for a lift stalled at one range for 2 or
    /// more blocks: 10–15 from a range centred at 10 or under, else 6–10.
    public static func neighbour(_ reps: Bounds) -> Bounds {
        reps.min + reps.max <= 20 ? Bounds(min: 10, max: 15) : Bounds(min: 6, max: 10)
    }

    private static func swap(_ slot: ReviewSlot) -> Change {
        let edits: [Edit] = slot.swapTo.map { [.swapExercise(slotKey: slot.slotKey, exerciseId: $0.exerciseId)] } ?? []
        return Change(
            id: "swap:\(slot.slotKey)",
            kind: .swap(
                slotKey: slot.slotKey, fromId: slot.exerciseId, toId: slot.swapTo?.exerciseId,
                startLoadLb: slot.swapTo?.startLoadLb),
            reason: "Still stalled after a reset: a new lift for the same muscle.", edits: edits)
    }

    private static func reps(_ slot: ReviewSlot, to: Bounds, rpe: Bounds?, reason: String) -> Change {
        Change(
            id: "reps:\(slot.slotKey)", kind: .reps(slotKey: slot.slotKey, from: slot.reps, to: to),
            reason: reason, edits: [.updatePrescription(slotKey: slot.slotKey, sets: nil, reps: to, rpe: rpe)])
    }

    /// The rep range, purpose or swap change for one slot, or none.
    private static func slotChange(
        _ slot: ReviewSlot, _ signals: LiftSignals, next: BlockPurpose, goal: TrainingGoal
    ) -> Change? {
        if signals.stalls > 0, signals.dropped { return swap(slot) }
        if goal != .muscle, slot.mechanic == .compound {
            let plan = next.plan
            guard slot.reps != plan.reps else { return nil }
            let reason = clip("\(next.name) weeks: \(span(plan.reps)) reps at RPE \(span(plan.rpe)), \(next.why).")
            return reps(slot, to: plan.reps, rpe: plan.rpe, reason: reason)
        }
        guard let range = slot.reps, signals.stalls > 0, slot.blocksAtRange >= 2 else { return nil }
        let to = neighbour(range)
        let reason = clip(
            "No new est. max at \(span(range)) in 2 runs of the program. \(span(to)) reps for a new stimulus.")
        return reps(slot, to: to, rpe: nil, reason: reason)
    }

    /// The next block and the changes proposed for it.
    public static func review(_ input: BlockReviewInput) -> NextBlock {
        let purpose = input.finished.purpose.next(for: input.goal)
        var signals: [String: LiftSignals] = [:]
        for slot in input.slots {
            signals[slot.slotKey] = LiftSignals(slot, start: input.finished.start, experience: input.experience)
        }
        // A one-week test keeps its sets: volume moves with the blocks either side of it.
        let volume =
            purpose == .test ? [] : BlockVolume.changes(input.slots, signals: signals, weekly: input.weeklySets)
        let sets = volume.map { change in
            let name = names[change.group] ?? change.group.rawValue
            let count = Int(abs(change.to - change.from))
            let sets = count == 1 ? "set" : "sets"
            let reason =
                change.to > change.from
                ? "No progress on \(name.lowercased()) with reps to spare: \(count) more hard \(sets) a week."
                : "\(name) got harder at the same loads, a sign of fatigue: \(count) fewer \(sets)."
            return Change(
                id: "sets:\(change.group.rawValue)", kind: .sets(group: change.group, from: change.from, to: change.to),
                reason: reason, edits: change.edits)
        }
        let slots = input.slots.compactMap { slot in
            signals[slot.slotKey].flatMap { slotChange(slot, $0, next: purpose, goal: input.goal) }
        }
        let changed = Set(volume.map(\.group))
        let kept = MuscleGroup.allCases.filter { group in
            !changed.contains(group) && input.slots.contains { $0.group == group }
        }
        return NextBlock(
            purpose: purpose, weeks: purpose == .test ? BlockPurpose.testWeeks : input.weeks, changes: sets + slots,
            kept: kept)
    }
}
