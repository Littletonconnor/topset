// What a finished block says about one lift, ported from
// packages/training/src/blockLift.ts: its own pace over the block, whether it
// got harder at the same weight (tired), whether it is stalled, and whether a
// lighter restart was already tried inside the block.

/// One slot of the program that just ended.
public struct ReviewSlot: Decodable, Hashable, Sendable {
    public struct Kind: Decodable, Hashable, Sendable {
        public var loadingType: LoadingType
        public var tracking: Tracking

        public init(loadingType: LoadingType, tracking: Tracking) {
            self.loadingType = loadingType
            self.tracking = tracking
        }
    }

    public struct SwapTo: Decodable, Hashable, Sendable {
        public var exerciseId: String
        public var startLoadLb: Double?

        public init(exerciseId: String, startLoadLb: Double?) {
            self.exerciseId = exerciseId
            self.startLoadLb = startLoadLb
        }
    }

    public var dayKey: String
    public var slotKey: String
    public var exerciseId: String
    public var sets: Int
    public var reps: Bounds?
    public var rpe: Bounds?
    public var scheme: Scheme?
    /// The exercise's primary muscle group, or nil when it has none.
    public var group: MuscleGroup?
    public var mechanic: Mechanic
    public var exercise: Kind
    /// The lift's sessions, most recent first, back past the block's start so stalls see their lookback.
    public var history: [Exposure]
    /// Blocks in a row at this rep range, the one that just ended included.
    public var blocksAtRange: Int
    /// The top swap candidate for this slot, when the caller has one.
    public var swapTo: SwapTo?

    public init(
        dayKey: String, slotKey: String, exerciseId: String, sets: Int, reps: Bounds?, rpe: Bounds?,
        scheme: Scheme? = nil, group: MuscleGroup?, mechanic: Mechanic, exercise: Kind, history: [Exposure],
        blocksAtRange: Int, swapTo: SwapTo? = nil
    ) {
        self.dayKey = dayKey
        self.slotKey = slotKey
        self.exerciseId = exerciseId
        self.sets = sets
        self.reps = reps
        self.rpe = rpe
        self.scheme = scheme
        self.group = group
        self.mechanic = mechanic
        self.exercise = exercise
        self.history = history
        self.blocksAtRange = blocksAtRange
        self.swapTo = swapTo
    }

    var asInput: NextTargetInput {
        NextTargetInput(
            rule: .double(),
            prescription: PrescriptionInput(
                sets: sets, reps: reps, rpe: rpe, target: .rpe, scheme: scheme ?? .straight),
            loadingType: exercise.loadingType,
            tracking: exercise.tracking,
            history: history)
    }
}

struct LiftSignals: Hashable, Sendable {
    /// Own pace over the prior for the lift; nil under 3 sessions.
    var ratio: Double?
    var tired: Bool
    var stalls: Int
    var dropped: Bool

    init(_ slot: ReviewSlot, start: String, experience: Experience) {
        let input = slot.asInput
        let block = slot.history.filter { $0.localDate >= start && !$0.deload }
        let points = block.compactMap { exposure in
            DoubleProgression.bestE1rm(input, exposure).map { PacePoint(localDate: exposure.localDate, e1rmLb: $0) }
        }
        let pct = Pace.own(points)
        ratio = pct.map { $0 / Pace.prior(experience, slot.mechanic) }
        tired = Self.ratingRose(input, block) || (pct ?? 0) < 0
        stalls = DoubleProgression.stallCount(input)
        dropped = Self.droppedInBlock(input, block)
    }

    /// A later session at the same load and reps rated 1 or more higher.
    private static func ratingRose(_ input: NextTargetInput, _ block: [Exposure]) -> Bool {
        let firsts: [(load: Double, reps: Int, rpe: Double)] = block.compactMap { exposure in
            guard let set = DoubleProgression.judgedSets(exposure, scheme: input.prescription.scheme).first,
                let rpe = DoubleProgression.ratedRpe(set)
            else { return nil }
            return (set.loadLb ?? 0, set.reps ?? 0, rpe)
        }
        return firsts.indices.contains { newer in
            firsts[(newer + 1)...].contains { older in
                older.load == firsts[newer].load && older.reps == firsts[newer].reps
                    && firsts[newer].rpe >= older.rpe + 1
            }
        }
    }

    /// The working load went down at some point inside the block.
    private static func droppedInBlock(_ input: NextTargetInput, _ block: [Exposure]) -> Bool {
        let assisted = input.isAssisted
        let loads = block.compactMap { exposure -> Double? in
            let sets = DoubleProgression.judgedSets(exposure, scheme: input.prescription.scheme)
            return sets.isEmpty ? nil : DoubleProgression.liftedLoad(sets, assisted: assisted)
        }
        return loads.indices.contains { newer in
            loads[(newer + 1)...].contains { older in assisted ? loads[newer] > older : loads[newer] < older }
        }
    }
}
