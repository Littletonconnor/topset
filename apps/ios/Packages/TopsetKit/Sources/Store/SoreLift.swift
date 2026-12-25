import Contracts
import Foundation
import SwiftData
import Training

/// A lift that hurt: where, what stands in for it, and how heavy it was, kept
/// on this phone. It is on hold until the lifter says it's better, then comes
/// back lighter and climbs a step with each workout.
public struct SoreLift: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var spot: SoreSpot
    /// The lift standing in; nil when the muscle itself hurts, or nothing spares the joint.
    public var insteadID: String?
    /// The program slots it left, as they were.
    var programID: String?
    var slots: [Slot] = []
    /// The heaviest working set of the day it hurt.
    public var loadLb: Double?
    /// When Today asks whether it's better.
    var askAt: Date
    /// How many times it has hurt.
    public var times = 1
    /// When the lifter brought it back; nil while it is on hold.
    public var backAt: Date?

    /// A program slot's reps and starting point, to put back.
    struct Slot: Codable, Hashable, Sendable {
        var key: String
        var reps: WireRange?
        var loadLb: Double?
    }

    static let key = "sore.lifts"
    /// Moves with every change, so Today knows to look again.
    public static let changedAtKey = "sore.changedAt"
    /// A lift nobody has asked about for this long is forgotten.
    private static let lasts: TimeInterval = 120 * 86_400

    public var name: String { Catalog.exercise(id)?.name ?? "" }
    public var isOnHold: Bool { backAt == nil }

    // MARK: On this phone

    public static func all(_ defaults: UserDefaults = .standard) -> [SoreLift] {
        guard let data = defaults.data(forKey: key) else { return [] }
        return Diagnostics.attempt { try JSONDecoder().decode([SoreLift].self, from: data) } ?? []
    }

    public static func find(_ id: String, defaults: UserDefaults = .standard) -> SoreLift? {
        all(defaults).first { $0.id == id }
    }

    /// The one to ask about today: on hold, and its days are up.
    public static func due(_ defaults: UserDefaults = .standard, at date: Date = .now) -> SoreLift? {
        all(defaults).first { $0.isOnHold && $0.askAt <= date }
    }

    func save(_ defaults: UserDefaults, at date: Date = .now) {
        let fresh = Self.all(defaults).filter { $0.id != id && date.timeIntervalSince($0.askAt) < Self.lasts }
        Self.write(fresh + [self], defaults)
    }

    /// Takes a hold back: the lift is as it was `before`, or never hurt.
    public static func undo(_ id: String, before: SoreLift?, defaults: UserDefaults = .standard) {
        write(all(defaults).filter { $0.id != id } + [before].compactMap(\.self), defaults)
    }

    private static func write(_ lifts: [SoreLift], _ defaults: UserDefaults) {
        guard let data = Diagnostics.attempt({ try JSONEncoder().encode(lifts) }) else { return }
        defaults.set(data, forKey: key)
        defaults.set(Date.now.timeIntervalSince1970, forKey: changedAtKey)
    }

    /// Not better yet: Today asks again in a week.
    public static func notYet(_ id: String, defaults: UserDefaults = .standard, at date: Date = .now) {
        guard var lift = find(id, defaults: defaults) else { return }
        lift.askAt = date.addingTimeInterval(Double(WayBack.days) * 86_400)
        lift.save(defaults, at: date)
        Diagnostics.note("sore lift not better yet", area: "workout")
    }

    /// The load of each workout back, for the way back's picture.
    @MainActor
    public func steps(in context: ModelContext) -> [Double] {
        guard let loadLb, loadLb > 0, let exercise = Catalog.exercise(id) else { return [] }
        return WayBack.loads(from: loadLb, loadingType: exercise.loadingType, gym: Self.gym(in: context))
    }

    @MainActor
    private static func gym(in context: ModelContext) -> GymInput {
        Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
    }
}

extension SoreLift {
    /// What a workout on the way back opens at.
    struct Step {
        var loadLb: Double?
        /// For a lift with no weight to take off, the share of its reps to do.
        var share: Double
        var because: String
    }

    /// Lifts on hold or on their way back: lighter on purpose, so never stuck.
    static func resting(_ defaults: UserDefaults = .standard, at date: Date = .now) -> Set<String> {
        Set(all(defaults).filter { $0.isResting(at: date) }.map(\.id))
    }

    /// On hold, or brought back in the last six weeks: long enough for its lighter workouts.
    func isResting(at date: Date) -> Bool {
        backAt.map { date < $0.addingTimeInterval(42 * 86_400) } ?? true
    }

    /// The step a lift opens at on `date`, or nil when it isn't on its way
    /// back. Each finished workout with the lift moves it up one.
    @MainActor
    static func step(
        _ exercise: CatalogExercise, gym: GymInput, in log: WorkoutLog, on date: Date
    ) -> Step? {
        guard !exercise.tracking.isMeasured, let lift = find(exercise.id, defaults: log.defaults),
            let backAt = lift.backAt
        else { return nil }
        let since = DateInterval(start: backAt, end: max(date, backAt))
        let workouts = Diagnostics.attempt { try log.context.fetch(WorkoutQuery.completed(in: since)) } ?? []
        let done = workouts.count { workout in
            workout.exercises.contains { own in
                own.exerciseID == exercise.id && own.sets.contains { $0.isLogged && $0.type.isWork }
            }
        }
        guard WayBack.shares.indices.contains(done) else { return nil }
        let share = WayBack.shares[done]
        // An assisted lift's number is help, so it takes fewer reps instead.
        guard let loadLb = lift.loadLb, loadLb > 0, exercise.tracking == .weightReps else {
            return Step(loadLb: nil, share: share, because: String(localized: "Easing back in with fewer reps."))
        }
        let loads = WayBack.loads(from: loadLb, loadingType: exercise.loadingType, gym: gym)
        return Step(
            loadLb: loads[done], share: 1,
            because: share < 1
                ? String(localized: "Easing back in. You were at \(loadText(loadLb)).")
                : String(localized: "Back to \(loadText(loadLb))."))
    }
}
