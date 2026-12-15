// The working load a calibration asks for, and calibrations for many lifts at
// once, each related lift worked out once. Ported from
// packages/training/src/calibration/firstLoad.ts.

extension Calibrate {
    /// The share of e1RM that lands `reps` at `rpe`: the e1RM formula solved for load.
    public static func share(reps: Int, rpe: Double) -> Double {
        30 / (30 + Double(reps) + 10 - rpe)
    }

    /// The working load for reps @ RPE: the estimate's light end while it is
    /// still finding the weight, halfway while settling, the estimate itself
    /// once calibrated. Rounded down to the gym, never under the lightest load
    /// the kit has; a floor pull under plate height goes on blocks.
    public static func load(
        _ calibration: Calibration,
        target: (reps: Int, rpe: Double),
        exercise: CalibrationExercise,
        gym: GymInput = .standard
    ) -> Double {
        let lightEnd: Double =
            switch calibration.state {
            case .finding: 1
            case .settling: 0.5
            case .calibrated: 0
            }
        let raw = calibration.e1rmLb * (1 - lightEnd * calibration.spread) * share(reps: target.reps, rpe: target.rpe)
        let floor = CalibrationPriors.lightest(loadingType: exercise.loadingType, gym: gym)
        return max(floor, Loads.snap(raw, loadingType: exercise.loadingType, gym: gym, mode: .down))
    }

    /// Calibrations for `ids`, following each lift's ratio to the lift it comes
    /// from. Histories are by exercise id, most recent first.
    public static func many(
        _ ids: [String],
        context: CalibrationContext,
        histories: [String: [Exposure]],
        exercise: (String) -> CalibrationExercise?
    ) -> [String: Calibration] {
        var done: [String: Calibration] = [:]
        var busy: Set<String> = []
        func resolve(_ id: String) -> Calibration? {
            if let hit = done[id] { return hit }
            guard let found = exercise(id), !busy.contains(id) else { return nil }
            busy.insert(id)
            let result = calibrate(found, history: histories[id] ?? [], context: context, related: resolve)
            busy.remove(id)
            done[id] = result
            return result
        }
        for id in ids { _ = resolve(id) }
        return done.filter { ids.contains($0.key) }
    }
}
