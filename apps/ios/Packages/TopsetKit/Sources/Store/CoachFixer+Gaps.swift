import Contracts
import Training

/// Filling a gap: a lift for a job none of the program's lifts does.
extension CoachFixer {
    /// The lift a coach adds first for each job. Its hand-picked swaps stand in where the gym lacks it.
    static let jobLifts: [MuscleJob: String] = [
        .legCurl: "seated-leg-curl", .hinge: "romanian-deadlift", .kneeExtension: "leg-extension",
        .verticalPull: "lat-pulldown", .row: "seated-cable-row", .upperChest: "incline-dumbbell-bench-press",
        .sideDelts: "cable-lateral-raise", .tricepsOverhead: "overhead-cable-triceps-extension",
        .biceps: "dumbbell-curl", .rearDelts: "reverse-pec-deck", .calves: "standing-calf-raise", .abs: "cable-crunch",
    ]
    static let gapSets = 3

    /// A triceps lift that keeps the arms down makes way for one that raises
    /// them, for the same sets. Any other job gets a lift of its own, once a
    /// week, while its muscle has room for the sets.
    func fill(_ job: MuscleJob) -> CoachFix? {
        guard let new = lift(for: job) else { return nil }
        if job == .tricepsOverhead,
            let last = held({ Catalog.exercise($0.exerciseID)?.movementPattern == "elbow_extension" }).last
        {
            return swap([last], for: new)
        }
        let now = PlanVolume.weekly(plan.days) { Catalog.exercise($0)?.input }.first { $0.group == job.group }
        guard (now?.sets ?? 0) + Double(Self.gapSets) <= PlanVolume.range(for: job.group).upperBound else { return nil }
        return add(new.id, sets: Self.gapSets, group: job.group, dayCount: 1)
    }

    /// The first lift the lifter can do that does the job.
    private func lift(for job: MuscleJob) -> CatalogExercise? {
        guard let lead = Self.jobLifts[job] else { return nil }
        let choices = [lead] + (ReadyProgram.library.lifts[lead]?.swaps ?? [])
        return choices.filter(isFree).compactMap { Catalog.exercise($0) }.first { $0.jobs.contains(job) }
    }

    /// The jobs a program leaves out, when that is worth a word: a first-year
    /// lifter learns the big lifts first, and two days have to leave things out.
    static func gaps(in plan: ProgramSpec, for lifter: Experience) -> [MuscleJob] {
        guard lifter != .new, plan.days.count > 2 else { return [] }
        return MuscleJob.gaps(plan.days.flatMap(\.prescriptions).compactMap { Catalog.exercise($0.exerciseID)?.job })
    }
}

extension CatalogExercise {
    fileprivate var job: MuscleJob.Exercise {
        MuscleJob.Exercise(id: id, movementPattern: movementPattern ?? "", primaryMuscles: primaryMuscles)
    }

    fileprivate var jobs: Set<MuscleJob> { MuscleJob.done(by: job) }
}
