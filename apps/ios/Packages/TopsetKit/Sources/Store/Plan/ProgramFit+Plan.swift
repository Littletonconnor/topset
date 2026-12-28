import Contracts
import Foundation
import SwiftData
import Training

/// The fit check for a plan on this phone: the lifter's week, session length,
/// limits and default gym from their profile, each lift from the catalog, and
/// the lifts they have never logged. Every program review shows it first.
extension ProgramFit {
    /// What the check reads about the lifter and their gym, apart from the models.
    public struct Context: Hashable, Sendable {
        public var lifter: Lifter
        /// The default gym's name, or nil when none is set up.
        public var gymName: String?
        /// Everything the gym has (`Gym.kit`).
        public var kit: Set<String>
        /// Lifts the lifter took out of it.
        public var removed: Set<String>
        /// The plan's lifts the lifter has logged before.
        public var logged: Set<String>

        public init(
            lifter: Lifter, gymName: String?, kit: Set<String> = [], removed: Set<String> = [],
            logged: Set<String> = []
        ) {
            self.lifter = lifter
            self.gymName = gymName
            self.kit = kit
            self.removed = removed
            self.logged = logged
        }
    }

    /// The fit check for `plan` against `context`.
    public init(plan: ProgramSpec, context: Context) {
        self.init(Self.input(for: plan, context: context))
    }

    /// What the check reads, from the plan and the lifter.
    static func input(for plan: ProgramSpec, context: Context) -> Input {
        let kit = context.gymName == nil ? nil : context.kit
        let days = plan.days.map { day in
            Day(
                name: day.name, weekday: day.weekday?.rawValue,
                minutes: PlanText.minutes(day),
                exercises: day.prescriptions.compactMap { item in
                    Catalog.exercise(item.exerciseID).map { exercise in
                        Exercise(
                            id: exercise.id, name: exercise.name, sets: item.sets,
                            movementPattern: exercise.movementPattern, primaryMuscles: exercise.primaryMuscles,
                            secondaryMuscles: exercise.secondaryMuscles,
                            missingEquipment: kit.map { GymGear.missing(exercise.equipment, owned: $0) } ?? [],
                            isRemoved: context.removed.contains(exercise.id))
                    }
                })
        }
        let ids = Set(plan.days.flatMap { $0.prescriptions.map(\.exerciseID) })
        return Input(
            weeks: plan.weeks, goal: Goal(rawValue: plan.goal) ?? .general, schedule: plan.schedule.rawValue,
            days: days, lifter: context.lifter, gym: context.gymName.map { Gym(name: $0) },
            focus: plan.focus.compactMap(Muscle.init(rawValue:)), newLifts: ids.subtracting(context.logged).count)
    }

    /// The lifter, their default gym and which of the plan's lifts they have logged, from the store.
    @MainActor
    public static func context(for plan: ProgramSpec, athlete: Athlete?, in modelContext: ModelContext) -> Context {
        let lifter = Lifter(
            weekdays: athlete?.trainingDays.map(\.rawValue) ?? [], sessionMinutes: athlete?.sessionMinutes,
            experience: athlete?.experience ?? .intermediate,
            constraints: athlete?.limits.map { Limit(area: $0.area, note: $0.note) } ?? [])
        let ids = Array(Set(plan.days.flatMap { $0.prescriptions.map(\.exerciseID) }))
        var descriptor = FetchDescriptor<WorkoutExercise>(predicate: #Predicate { ids.contains($0.exerciseID) })
        descriptor.propertiesToFetch = [\.exerciseID]
        let logged = Set((Diagnostics.attempt { try modelContext.fetch(descriptor) } ?? []).map(\.exerciseID))
        let gym = athlete?.defaultGym
        return Context(
            lifter: lifter, gymName: gym?.name, kit: gym?.kit ?? [], removed: Set(gym?.removedExercises ?? []),
            logged: logged)
    }

    /// The fit check for `plan`, from the lifter and gym on this phone. Call it
    /// when the plan changes and keep the result; it reads the store.
    @MainActor
    public static func check(_ plan: ProgramSpec, in modelContext: ModelContext) -> ProgramFit {
        let athlete = Profile(context: modelContext).current()
        return ProgramFit(plan: plan, context: context(for: plan, athlete: athlete, in: modelContext))
    }
}
