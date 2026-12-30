import Contracts
import Foundation
import SwiftData
import Training

extension WorkoutLog {
    /// Starts a program day: each exercise with the day's sets, reps and
    /// target effort, pre-filled with the progression rule's next load when
    /// there is one, else the program's starting load. This week's changes to
    /// the day ("This week only", an accepted session adjustment) apply first.
    /// Returns the workout already running instead, if there is one.
    /// After two weeks away it picks the program up, with two sets of each lift.
    public func start(
        _ day: ProgramDay, for athlete: Athlete?, at date: Date = .now, size: WorkoutSize = .init()
    ) -> Workout {
        let allSets = size.sets == .all
        var watch = Stopwatch()
        if let running = activeWorkout() { return running }
        let book = ProgramBook(context: context, defaults: defaults)
        let program = book.activeProgram()
        // A planned day done before the program's first day starts the program
        // that day, so it counts as week 1 everywhere: Home, Programs and the server.
        if let program, program.calendar?.hasStarted(now: date) == false {
            book.start(program, on: date, at: date)
        }
        let layoff = program.flatMap { book.layoff(of: $0, at: date) }
        if let program, layoff != nil { book.pickUp(program, on: date) }
        var plan =
            program.map { book.thisWeek(day, in: $0, at: date, allSets: allSets) } ?? SessionPlan(day: day, changes: [])
        if layoff != nil && !allSets || size.sets == .two { plan.ease() }
        let slots = Self.slots(of: plan, minutes: size.minutes, focus: program?.current?.plan.focus ?? [])
        let warmsUp = athlete?.preferences?.suggestWarmups == true
        // Everything is read before the first row is written.
        let opening = readingOnce()
        opening.readAhead(
            of: Set(slots.map(\.prescription.exerciseID)), calibrating: { _, stats in warmsUp || stats == nil },
            before: date)
        let readMs = watch.lap()
        let workout = Workout(name: day.name, startedAt: date)
        workout.programID = program?.id
        workout.dayKey = program == nil ? nil : day.dayKey
        context.insert(workout)
        for (index, slot) in slots.enumerated() {
            guard let exercise = Catalog.exercise(slot.prescription.exerciseID) else { continue }
            opening.add(exercise, to: workout, slot: slot, position: index + 1)
        }
        markDeload(workout, plan: plan, program: program)
        tidySupersets(workout.orderedExercises)
        if warmsUp {
            for exercise in workout.orderedExercises { opening.fillWarmUps(exercise) }
        }
        // A superset rests after the round, as long as its last lift's rest.
        for block in workout.blocks where block.count > 1 {
            let rest = block.last?.supersetRestSeconds
            for lift in block { lift.supersetRestSeconds = rest }
        }
        let writeMs = watch.lap()
        commit(workout, at: date)
        let saveMs = watch.lap()
        Diagnostics.timing(
            "workout started", area: "workout", watch.wait(budget: Budget.openWorkout),
            [
                "plan": .name("program"), "exercises": .int(slots.count), "cut_to_minutes": .int(size.minutes ?? 0),
                "two_sets": .bool(plan.isEasy), "read_ms": .double(readMs), "write_ms": .double(writeMs),
                "save_ms": .double(saveMs),
            ])
        return workout
    }

    /// The day's lifts, or the ones that stay in `minutes`, at the sets each keeps.
    private static func slots(of plan: SessionPlan, minutes: Int?, focus: [String]) -> [SessionPlan.Slot] {
        guard let minutes else { return plan.slots }
        let sets = ShortWorkout.sets(plan.slots.map(\.prescription), minutes: minutes, focus: focus)
        return zip(plan.slots, sets).compactMap { slot, count in
            slot.prescription.kept(count).map { kept in
                var slot = slot
                slot.prescription = kept
                return slot
            }
        }
    }

    /// Marks a lighter session so progression skips it, and in a planned
    /// deload week says why every lift is lighter where nothing else does.
    private func markDeload(_ workout: Workout, plan: SessionPlan, program: Program?) {
        workout.deload = plan.deload
        guard let calendar = program?.calendar, let deload = program?.current?.plan.deload,
            deload.weeks.contains(calendar.week(of: workout.startedAt)),
            !calendar.isEasy(week: calendar.week(of: workout.startedAt))
        else { return }
        let reason = Self.deloadReason(deload)
        for entry in workout.orderedExercises where entry.targetReason == nil { entry.targetReason = reason }
    }

    /// "Deload week: lighter weights, 1 set fewer. Stop at RPE 6." for Today and
    /// the workout alike; "Stop with 4 or more reps left." in a lifter's first year.
    public static func deloadReason(_ deload: PlanDeload, effort: EffortScale = .current) -> String {
        let change = deloadChange(deload)
        return effort == .rpe
            ? String(localized: "\(change). Stop at RPE 6.")
            : String(localized: "\(change). Stop with 4 or more reps left.")
    }

    /// "Deload week: lighter weights, 1 set fewer". Each lift shows its own weight.
    static func deloadChange(_ deload: PlanDeload) -> String {
        var parts: [String] = []
        if deload.loadPct < 0 { parts.append(String(localized: "lighter weights")) }
        if deload.setsDelta < 0 {
            let fewer = abs(deload.setsDelta)
            parts.append(fewer == 1 ? String(localized: "1 set fewer") : String(localized: "\(fewer) sets fewer"))
        }
        let week = String(localized: "Deload week")
        return parts.isEmpty ? week : "\(week): \(parts.joined(separator: ", "))"
    }

    /// A lift swapped in for one the program planned keeps that slot's reps
    /// and effort, at a load that fits them. Nil when the old lift wasn't
    /// planned in reps, or the new one has no load to fit: a pull-up in for a
    /// pulldown keeps the reps the lifter does pull-ups for.
    func addPlanned(_ replacement: CatalogExercise, sets: Int, from old: WorkoutExercise, for athlete: Athlete?)
        -> WorkoutExercise?
    {
        guard let workout = old.workout, let slotKey = old.slotKey, let reps = old.repRange,
            replacement.tracking == .weightReps, replacement.loadingType != .bodyweight
        else { return nil }
        let prescription = Prescription(
            slotKey: slotKey, exerciseID: replacement.id, sets: sets, reps: WireRange(min: reps.min, max: reps.max),
            target: .rpe, rpe: old.rpeRange.map { WireRange(min: $0.min, max: $0.max) })
        let last = workout.exercises.map(\.position).max() ?? 0
        let slot = SessionPlan.Slot(prescription: prescription, loadLb: nil, loadPct: 0)
        let entry = add(replacement, to: workout, slot: slot, position: last + 1)
        if athlete?.preferences?.suggestWarmups == true { fillWarmUps(entry) }
        return entry
    }

    @discardableResult
    private func add(_ exercise: CatalogExercise, to workout: Workout, slot: SessionPlan.Slot, position: Int)
        -> WorkoutExercise
    {
        let prescription = slot.prescription
        let gym = gymInput.forLift(exercise)
        let stats = self.stats(of: exercise.id)
        let opening = OpeningLoad(
            slot, exercise: exercise, stats: stats, gym: gym, on: workout.startedAt, log: self)
        let load = opening.loadLb
        // A hold, carry or piece of cardio aims for the progression's next
        // time or distance, else the program's own, else a starting plan.
        let programmed = MeasureRange(plan: prescription.target)
        let measure =
            exercise.tracking.isMeasured
            ? stats?.nextMeasure ?? programmed
                ?? MeasureRange.starting(tracking: exercise.tracking, scale: exercise.scale)
            : nil
        let reps = measure == nil ? prescription.reps.map { Bounds(min: $0.min, max: $0.max) } : nil
        let plan = PrescriptionInput(
            sets: prescription.sets,
            reps: reps,
            rpe: prescription.rpe.map { Bounds(min: $0.min, max: $0.max) },
            target: load.map { .load(lb: $0) } ?? .rpe
        )
        let entry = WorkoutExercise(
            exercise: exercise,
            position: position,
            plan: plan,
            targetLoadLb: load,
            lastTime: stats.flatMap { exercise.lastTimeText($0.lastSets) }
        )
        entry.measure = measure
        entry.workout = workout
        entry.note = prescription.note
        entry.targetReason = opening.because?.isEmpty == false ? opening.because : nil
        entry.slotKey = prescription.slotKey
        entry.percent = opening.percent?.pct
        entry.maxLb = opening.percent?.maxLb
        entry.amrapLast = prescription.amrapLast && !opening.findsMax
        if opening.findsMax { (entry.repsMin, entry.repsMax) = (5, 5) }
        entry.superset = prescription.superset
        entry.restSeconds = prescription.superset == nil ? prescription.restSeconds : nil
        entry.supersetRestSeconds = prescription.superset == nil ? nil : prescription.restSeconds
        context.insert(entry)
        var rows =
            measure.map { Prefill.measuredSets(sets: plan.sets, loadLb: load, measure: $0) }
            ?? opening.rows(plan, stats: stats)
        // A top set and back-offs: the sets after the first go lighter by the program's percent.
        entry.takeStyle(SchemeSettings(prescription))
        if let lighter = slot.lighter, let percent = opening.percent {
            let load = ProgramSpec.load(pct: lighter.pct, maxLb: percent.maxLb, exercise: exercise, gym: gym)
            rows = Self.afterHeavyRep(rows, reps: lighter.reps, loadLb: load)
        }
        if prescription.scheme == .topBackoff, let pct = prescription.backoffPct {
            rows = Prefill.backOffs(rows, pct: pct) { Loads.snap($0, loadingType: exercise.loadingType, gym: gym) }
        }
        for (index, row) in rows.enumerated() {
            let set = WorkoutSet(position: index + 1, row: row)
            if opening.sets.indices.contains(index) { set.ownReps = opening.sets[index].reps }
            insertSet(set, into: entry)
        }
        return entry
    }
}
