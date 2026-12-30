import Foundation
import Store
import Training

/// How long to rest after a set: the lifter's setting for compound or accessory
/// work, unless the lift has a rest of its own: one the lifter or their AI set, or one picked today.
/// Warm-ups start no rest, except the last one before the working sets, which
/// gets a short breather; no timer starts when the lifter turned that off. In
/// a superset there's no rest until the round is done, then its own rest. Rest runs only between sets:
/// the last set of a lift, or a superset's last round, starts none, because
/// what follows is the next exercise. Between a set and its mini sets runs
/// the style's short pause, and none before a drop.
enum RestPolicy {
    static let warmupSeconds = 60
    /// A rest end noticed later than this was missed by the screen: the app
    /// was in the background, where the notification sounded it.
    static let lateCueSeconds: TimeInterval = 2

    /// Whether the workout screen taps and chimes for a rest that ended at
    /// `endedAt`: only with the app open, on time.
    static func cuesInApp(endedAt: Date?, active: Bool, now: Date = .now) -> Bool {
        guard active else { return false }
        return now.timeIntervalSince(endedAt ?? now) < lateCueSeconds
    }

    static func seconds(after set: WorkoutSet, athlete: Athlete?) -> Int {
        let preferences = athlete?.preferences
        // A HIIT workout is its clock, whatever the setting says about lifting.
        if let lift = set.exercise, lift.isCircuit, set.type.isWork {
            guard !endsLift(set) else { return 0 }
            return SupersetOrder.roundContinues(after: set) ? lift.circuitRestSeconds ?? 0 : roundRest(of: lift)
        }
        guard preferences?.restAutostart ?? true, !endsLift(set) else { return 0 }
        if let pause = partPause(after: set) { return pause }
        if set.type == .warmup { return endsWarmUps(set) ? warmupSeconds : 0 }
        guard let lift = set.exercise, lift.superset != nil else { return usual(after: set.exercise, preferences) }
        if SupersetOrder.roundContinues(after: set) { return 0 }
        return fullSeconds(of: lift, athlete: athlete)
    }

    /// The short pause before a set's next mini set (rest-pause, myo-reps),
    /// or none before a drop; nil when no part comes next, and the usual
    /// rest runs.
    static func partPause(after set: WorkoutSet) -> Int? {
        guard let lift = set.exercise, let style = lift.style else { return nil }
        let sets = lift.orderedSets
        guard let index = sets.firstIndex(where: { $0.id == set.id }), sets.indices.contains(index + 1),
            sets[index + 1].type.isPart, !sets[index + 1].isLogged
        else { return nil }
        return style.pauseSeconds
    }

    /// True when `set` is the last one left to do of its lift, or of its
    /// superset: once it's logged, the next set belongs to another exercise.
    static func endsLift(_ set: WorkoutSet) -> Bool {
        guard let lift = set.exercise else { return false }
        let lifts = lift.superset == nil ? [lift] : lift.supersetLifts
        // Logging a working set passes the warm-ups still open.
        return lifts.allSatisfy { other in
            other.sets.allSatisfy { $0.id == set.id || !$0.isToDo || (set.type.isWork && $0.type == .warmup) }
        }
    }

    /// True when `set` is the last warm-up left of its lift, or of its
    /// superset: once it's logged, the working sets come next.
    static func endsWarmUps(_ set: WorkoutSet) -> Bool {
        guard set.type == .warmup, let lift = set.exercise else { return false }
        let lifts = lift.superset == nil ? [lift] : lift.supersetLifts
        return lifts.allSatisfy { other in
            other.sets.allSatisfy { $0.id == set.id || $0.type != .warmup || !$0.isToDo }
        }
    }

    /// The lift's own rest, else the usual by the lifter's settings, ignoring supersets.
    static func usualSeconds(after lift: WorkoutExercise, athlete: Athlete?) -> Int {
        usual(after: lift, athlete?.preferences)
    }

    /// The whole rest for a lift, asked for by name: its superset's rest after
    /// the round, else its own.
    static func fullSeconds(of lift: WorkoutExercise, athlete: Athlete?) -> Int {
        if lift.isCircuit { return roundRest(of: lift) }
        guard lift.superset != nil else { return usual(after: lift, athlete?.preferences) }
        return lift.supersetRestSeconds ?? usual(after: lift.supersetLifts.last, athlete?.preferences)
    }

    /// After a round of a HIIT workout.
    private static func roundRest(of lift: WorkoutExercise) -> Int {
        lift.supersetRestSeconds ?? HIITPlan.usualRoundRest
    }

    /// The rest set on this lift, else exactly the lifter's setting for its mechanic.
    private static func usual(after lift: WorkoutExercise?, _ preferences: Preferences?) -> Int {
        lift?.restSeconds
            ?? Catalog.defaultRest(lift?.exerciseID ?? "", preferences?.rest ?? RestSetting())
    }

    /// The seconds-left marks to wait for, in order: 3, 2 and 1 for a light
    /// tap each, then 0 for the end. A mark already passed is left out, so a
    /// rest resumed or cut under 3 s never taps late.
    static func countdownMarks(remaining: TimeInterval) -> [Double] {
        [3.0, 2.0, 1.0].filter { $0 < remaining } + [0]
    }

    /// True when the row's RPE tag should ask about this set. Working sets by
    /// default; drop and failure sets too when asked every set. Never a warm-up, nor a HIIT workout's set,
    /// where the next move is seconds away.
    static func asksForRPE(after set: WorkoutSet, athlete: Athlete?) -> Bool {
        if set.exercise?.isCircuit == true { return false }
        let prompt = athlete?.preferences?.rpePrompt ?? .working
        return switch prompt {
        case .never: false
        case .working: set.type == .working
        case .every: set.type != .warmup
        }
    }
}
