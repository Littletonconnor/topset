import Contracts
import Foundation
import SwiftData
import Training

/// Reads a year of workouts for what each muscle did on each number of sets.
/// Reads only, off the main actor; the change goes through `ProgramBook`.
public struct OwnSetsReader {
    static let days = 365
    /// Two numbers with 5 weeks each: anything shorter has nothing to compare.
    fileprivate static let leastDays = 70
    fileprivate static let day: TimeInterval = 86_400

    let context: ModelContext
    let defaults: UserDefaults

    init(context: ModelContext, defaults: UserDefaults = .standard) {
        self.context = context
        self.defaults = defaults
    }

    /// The one muscle worth telling the lifter about today.
    @concurrent
    public static func due(in container: ModelContainer, at date: Date) async -> OwnSetsFind? {
        OwnSetsReader(context: ModelContext(container)).due(at: date)
    }

    /// What the log says about one muscle, for the sheet that changes its sets.
    @concurrent
    public static func read(_ group: MuscleGroup, in container: ModelContainer, at date: Date) async -> OwnSets? {
        OwnSetsReader(context: ModelContext(container)).read([group], at: date).first
    }

    /// Nil in a program's last week, when what's next asks its own questions, and while losing weight on purpose.
    func due(at date: Date = .now) -> OwnSetsFind? {
        let reviewer = BlockReviewer(context: context)
        guard let program = reviewer.activeProgram(), let plan = program.current?.plan, let schedule = program.calendar,
            schedule.hasStarted(now: date), schedule.week(of: date) < schedule.weeks, !isLosing(at: date)
        else { return nil }
        let memory = OwnSetsMemory.read(defaults)
        let quiet =
            memory.quiet(at: date) + CoachMemory.read(defaults).waiting(at: date)
            + (BringUpRun.current(for: program, defaults: defaults)?.moved ?? [])
        let groups = PlanVolume.weekly(plan.days) { Catalog.exercise($0)?.input }.map(\.group)
            .filter { !quiet.contains($0) }
        return read(groups, plan: plan, at: date).compactMap { own in
            OwnSetsFind(own, program: program, plan: plan) { reviewer.plan(program, moving: own.group, by: $0) }
        }.max { $0.weight < $1.weight }
    }

    private func isLosing(at date: Date) -> Bool {
        WeightGoal.running(defaults, at: date).map { $0.direction == .lose }
            ?? CoachMemory.read(defaults).isLosingOnPurpose(at: date)
    }

    /// - Parameter plan: whose lifts are read first when two have been trained as long.
    func read(_ groups: [MuscleGroup], plan: ProgramSpec? = nil, at date: Date = .now) -> [OwnSets] {
        let log = Log(in: context, before: date)
        guard !log.weeks.isEmpty else { return [] }
        let sore = SoreLift.resting(defaults, at: date)
        let start = date.addingTimeInterval(-Double(Self.days) * Self.day)
        let weighIns = BodyQuery.weighIns(since: start, before: date, in: context).reversed()
            .map { BodyEntry(localDate: $0.localDate, value: $0.value) }
        let first = plan?.days.flatMap(\.prescriptions).map(\.exerciseID) ?? []
        return groups.compactMap { group in
            let lifts = log.lifts(of: group, first: first).filter { !sore.contains($0.exerciseID) }
            return OwnSets.read(group, weeks: log.weeks(of: group), lifts: lifts, weighIns: weighIns)
        }
    }
}

extension OwnSetsReader {
    /// The year's finished weeks: each muscle's sets, and each lift's best day.
    fileprivate struct Log {
        private(set) var weeks: [WeekVolume] = []
        private var points: [String: [PacePoint]] = [:]

        init(in context: ModelContext, before date: Date) {
            // This week isn't over, so its sets say nothing yet.
            let monday = LocalDay.weekStart(LocalDate.string(for: date))
            let start = date.addingTimeInterval(-Double(OwnSetsReader.days) * OwnSetsReader.day)
            let window = DateInterval(start: start, end: date)
            var descriptor = WorkoutQuery.completed(in: window)
            descriptor.relationshipKeyPathsForPrefetching = [\.exercises]
            // A lighter week is light on purpose, and so is the easy one after a break.
            let easy = Self.easyDays(in: context)
            let workouts = (Diagnostics.attempt { try context.fetch(descriptor) } ?? []).reversed()
                .filter { workout in
                    !workout.deload && workout.localDate < monday && !easy.contains { $0.contains(workout.startedAt) }
                }
            guard let oldest = workouts.first,
                LocalDay.daysBetween(oldest.localDate, monday) >= OwnSetsReader.leastDays
            else { return }
            var sets: [PersistentIdentifier: [SetInput]] = [:]
            for set in Diagnostics.attempt({ try context.fetch(WorkoutQuery.sets(in: window)) }) ?? []
            where set.isLogged {
                guard let exercise = set.exercise?.persistentModelID else { continue }
                sets[exercise, default: []].append(set.input)
            }
            var catalog: ExerciseCatalog = [:]
            let sessions = workouts.map { workout in
                SessionInput(
                    localDate: workout.localDate,
                    exercises: workout.exercises.map { entry in
                        catalog[entry.exerciseID] =
                            catalog[entry.exerciseID] ?? Catalog.exercise(entry.exerciseID)?.input
                        return SessionExerciseInput(
                            exerciseId: entry.exerciseID, sets: sets[entry.persistentModelID] ?? [])
                    })
            }
            for session in sessions {
                for entry in session.exercises {
                    add(entry, on: session.localDate, exercise: catalog[entry.exerciseId])
                }
            }
            weeks = Volume.weekly(sessions.map(Self.unrated), catalog: catalog)
        }

        private static func easyDays(in context: ModelContext) -> [DateInterval] {
            let programs = Diagnostics.attempt { try context.fetch(ProgramQuery.all()) } ?? []
            return programs.filter { !$0.resumes.isEmpty }.flatMap { $0.calendar?.easyWeeks ?? [] }
        }

        /// Every working set counts, however it was rated, as in the program's own numbers.
        private static func unrated(_ session: SessionInput) -> SessionInput {
            var session = session
            for index in session.exercises.indices {
                for set in session.exercises[index].sets.indices { session.exercises[index].sets[set].rpe = nil }
            }
            return session
        }

        private mutating func add(_ entry: SessionExerciseInput, on day: String, exercise: ExerciseInput?) {
            guard let exercise, exercise.tracking == .weightReps,
                let best = E1RM.best(
                    entry.sets.filter(\.type.isWork), tracking: exercise.tracking, loadingType: exercise.loadingType)
            else { return }
            points[entry.exerciseId, default: []].append(PacePoint(localDate: day, e1rmLb: best.e1rmLb))
        }

        func weeks(of group: MuscleGroup) -> [OwnSets.Week] {
            weeks.map { .init(weekOf: $0.weekOf, sets: $0.byGroup[group.rawValue] ?? 0) }
        }

        /// The lifts that train a muscle directly: the program's own in its order, then the rest by days logged.
        func lifts(of group: MuscleGroup, first: [String]) -> [OwnSets.Lift] {
            let own = points.filter { id, _ in
                Catalog.exercise(id).map { exercise in
                    MuscleCredits(exercise.input).groups.contains { $0.0 == group && $0.1 == MuscleCredits.primary }
                } ?? false
            }
            let order =
                first
                + own.keys.filter { !first.contains($0) }
                .sorted { (own[$1]?.count ?? 0, $0) < (own[$0]?.count ?? 0, $1) }
            var seen: Set<String> = []
            return order.compactMap { id in
                guard seen.insert(id).inserted, let points = own[id] else { return nil }
                return OwnSets.Lift(exerciseID: id, points: points)
            }
        }
    }
}
