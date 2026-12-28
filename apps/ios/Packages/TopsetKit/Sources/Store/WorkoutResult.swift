import Foundation
import Training

/// What a finished workout showed: the summary screen's content.
public struct WorkoutResult: Hashable, Sendable {
    public struct Best: Hashable, Sendable, Identifiable {
        public var exerciseID: String
        public var name: String
        public var best: PersonalBest
        /// The best e1RM before this workout, so the summary can say how far it moved.
        public var previousLb: Double?
        public var id: String { exerciseID }

        public init(exerciseID: String, name: String, best: PersonalBest, previousLb: Double? = nil) {
            self.exerciseID = exerciseID
            self.name = name
            self.best = best
            self.previousLb = previousLb
        }
    }

    public struct NextTime: Hashable, Sendable, Identifiable {
        public var exerciseID: String
        public var name: String
        public var loadLb: Double?
        /// The rep range to aim for next time, when the lift has one.
        public var reps: Bounds?
        /// "Hit 8, 8, 8. Adding 5 lb."
        public var because: String
        public var decision: NextTargetResult.Decision
        /// The working sets logged today, in order.
        public var sets: [SetInput]
        /// True when the load is added to bodyweight (BW+), so sets read "+25 × 8".
        public var addedLoad: Bool
        /// How sure Topset was of this lift's weight going in.
        public var calibration: CalibrationState
        /// For a hold, carry or piece of cardio: the time and distance to aim for next time.
        public var measure: MeasureRange?
        /// The numbers the lift logs, so its sets read as they did in the workout.
        public var columns: SetColumns?
        /// Last time's working sets of this lift, before today's.
        public var lastTime: [SetInput]
        /// The working sets the plan asked for, so the summary can say "3 of 4 sets done."
        public var plannedSets: Int?
        /// The plan's RPE range, so the summary can name the effort that adds weight.
        public var rpe: Bounds?
        /// A new lifter's barbell compound: it adds weight once every set hits
        /// its reps, not the top of the range.
        public var linear: Bool
        /// The program names the weight as a percent of the lifter's max, so no reps today add to it.
        public var isPercent = false
        /// The sets that differ from the rest next time, on a lift that climbs one set at a time.
        public var climb: Climb
        /// The lift's best e1RM before this workout, so a rating added later is judged against the same one.
        var previousBestLb: Double?
        public var id: String { exerciseID }

        public init(
            exerciseID: String,
            name: String,
            loadLb: Double?,
            reps: Bounds? = nil,
            because: String,
            decision: NextTargetResult.Decision,
            sets: [SetInput] = [],
            addedLoad: Bool = false,
            calibration: CalibrationState = .calibrated,
            measure: MeasureRange? = nil,
            columns: SetColumns? = nil,
            lastTime: [SetInput] = [],
            plannedSets: Int? = nil,
            rpe: Bounds? = nil,
            linear: Bool = false,
            climb: Climb = Climb()
        ) {
            self.exerciseID = exerciseID
            self.name = name
            self.loadLb = loadLb
            self.reps = reps
            self.because = because
            self.decision = decision
            self.sets = sets
            self.addedLoad = addedLoad
            self.calibration = calibration
            self.measure = measure
            self.columns = columns
            self.lastTime = lastTime
            self.plannedSets = plannedSets
            self.rpe = rpe
            self.linear = linear
            self.climb = climb
        }

        /// Today's top set against last time's, when it beat it.
        public var versusLastTime: VersusLastTime? {
            guard measure == nil else { return nil }
            let assisted = columns?.columns.contains(.load(.assist)) ?? false
            return VersusLastTime.gain(name: name, today: sets, last: lastTime, assisted: assisted)
        }

        /// True when the weight goes up or down, which the summary shows in accent.
        public var changesLoad: Bool { decision == .addLoad || decision == .drop || decision == .deload }
    }

    public var workoutID: String
    public var name: String
    public var startedAt: Date
    public var figures: WorkoutFigures
    public var bests: [Best]
    public var nextTimes: [NextTime]
    /// The workout's biggest gain on last time, the Workout complete screen's first line.
    public var lead: VersusLastTime? { VersusLastTime.lead(nextTimes.compactMap(\.versusLastTime)) }
    /// A lighter week to offer, when this workout found a second lift stalled this week.
    public var earlyDeload: EarlyDeload?
    /// A lighter session: its lifts go back up next time.
    public var deload: Bool
    /// Planned lifts finished without a set, which `nextTimes` leaves out.
    public var skippedLifts: Int
    /// Days since the workout before this one, when it is the first after two weeks away.
    public var daysAway: Int?

    public init(
        workoutID: String, name: String, startedAt: Date, figures: WorkoutFigures, bests: [Best],
        nextTimes: [NextTime], earlyDeload: EarlyDeload? = nil, deload: Bool = false,
        skippedLifts: Int = 0, daysAway: Int? = nil
    ) {
        self.workoutID = workoutID
        self.name = name
        self.startedAt = startedAt
        self.figures = figures
        self.bests = bests
        self.nextTimes = nextTimes
        self.earlyDeload = earlyDeload
        self.deload = deload
        self.skippedLifts = skippedLifts
        self.daysAway = daysAway
    }

    /// The best set on this lift today, if it was one.
    public func best(for exerciseID: String) -> Best? {
        bests.first { $0.exerciseID == exerciseID }
    }
}
