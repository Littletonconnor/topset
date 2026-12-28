import Contracts
import Foundation
import Training

/// What a workout of the program does on its way to the day, and in the weeks after it.
extension ProgramBook {
    /// The day fitted to the build-up: the tested lifts at that week's weights,
    /// the others at fewer sets in the last two weeks. After it, a week at two
    /// sets each, and the tested lifts open from their new maxes.
    func toMaxDay(_ plan: SessionPlan, of day: ProgramDay, in program: Program, week: Int) -> SessionPlan {
        guard let run = MaxDayRun.read(defaults), let days = program.current?.plan.days,
            let calendar = program.calendar
        else { return plan }
        let weeks = MaxDayWeeks(run: run, days: days, calendar: calendar)
        let date = weeks.date(of: day, week: week)
        guard let stretch = run.week(on: date) else { return afterMaxDay(run, plan, on: date) }
        guard !run.isDone else { return plan }
        let doses = run.testing(defaults).compactMap { lift in
            weeks.dose(lift, on: day, week: week).map { (lift: lift, dose: $0) }
        }
        var fitted = plan
        // On any days a workout with none of them can still come up: half of it.
        fitted.keepOthers(week: doses.isEmpty ? min(stretch, 5) : stretch, besides: Set(doses.map(\.lift.exerciseID)))
        for (lift, dose) in doses.reversed() where !fitted.setWork(lift, to: dose) {
            // Taken out for the week by the lifter: it stays out.
            guard !day.prescriptions.contains(where: { $0.exerciseID == lift.exerciseID }) else { continue }
            fitted.open(with: lift, at: dose)
        }
        if stretch == MaxDay.weeks { fitted.deload = true }
        return fitted
    }

    /// Days past it before a lift not trained since is left to its own numbers.
    private static let daysAfter = 28

    private func afterMaxDay(_ run: MaxDayRun, _ plan: SessionPlan, on date: Date) -> SessionPlan {
        let out = run.daysOut(on: date)
        guard run.isDone, out < 0, out > -Self.daysAfter else { return plan }
        var easier = plan
        if out >= -7 { easier.ease() }
        let gym = Profile(context: context).current()?.defaultGym?.input ?? WeightUnit.current.standardGym
        let dayAfter = run.date.addingTimeInterval(86_400)
        for index in easier.slots.indices {
            let slot = easier.slots[index].prescription
            // One heavy rep says nothing about sets of eight, so the first workout back is worked out from the max.
            guard let lift = run.lifts.first(where: { $0.exerciseID == slot.exerciseID }), slot.target.percent == nil,
                easier.slots[index].loadLb == nil, let reps = slot.reps,
                let exercise = Catalog.exercise(lift.exerciseID),
                (ExerciseStatsQuery.stats(for: lift.exerciseID, in: context)?.lastPerformedAt ?? .distantPast)
                    < dayAfter
            else { continue }
            let left = RPE.repsInReserve(slot.rpe?.max ?? MaxDay.singleRPE)
            easier.slots[index].loadLb = Loads.snap(
                E1RM.loadForReps(e1rmLb: lift.nowLb, reps: Int(reps.max), rir: left),
                loadingType: exercise.loadingType, gym: gym, mode: .down)
        }
        return easier
    }
}

extension SessionPlan {
    /// Every lift but the tested ones at that week's share of its sets.
    fileprivate mutating func keepOthers(week: Int, besides tested: Set<String>) {
        slots = slots.compactMap { slot in
            guard !tested.contains(slot.prescription.exerciseID) else { return slot }
            var slot = slot
            slot.prescription.sets = MaxDay.otherSets(slot.prescription.sets, week: week)
            return slot.prescription.sets > 0 ? slot : nil
        }
    }

    /// Puts the week's work on the lift's own slot; false when the day has none.
    fileprivate mutating func setWork(_ lift: MaxDayRun.Lift, to dose: MaxDay.Dose) -> Bool {
        guard let index = slots.firstIndex(where: { $0.prescription.exerciseID == lift.exerciseID }) else {
            return false
        }
        slots[index] = Slot(slots[index].prescription, lift, dose, from: slots[index].from)
        // Written twice on a day, it is trained once.
        let kept = slots[index].prescription.slotKey
        slots.removeAll { $0.prescription.exerciseID == lift.exerciseID && $0.prescription.slotKey != kept }
        return true
    }

    /// A lift the program doesn't have goes first.
    fileprivate mutating func open(with lift: MaxDayRun.Lift, at dose: MaxDay.Dose) {
        let own = Prescription(
            slotKey: "max-day-\(lift.kind.rawValue).1", exerciseID: lift.exerciseID, sets: dose.sets, reps: nil,
            target: .rpe)
        slots.insert(Slot(own, lift, dose, from: nil), at: 0)
    }
}

extension SessionPlan.Slot {
    fileprivate init(
        _ written: Prescription, _ lift: MaxDayRun.Lift, _ dose: MaxDay.Dose, from: ProgramDay.Source?
    ) {
        var slot = written
        slot.superset = nil
        slot.scheme = .straight
        slot.bySet = []
        slot.amrapLast = false
        slot.sets = dose.allSets
        slot.reps = WireRange(min: dose.single == nil ? Double(dose.reps) : 1, max: Double(dose.reps))
        slot.rpe = WireRange(min: dose.rpe, max: dose.rpe)
        slot.target = .percentOfE1RM(dose.single ?? dose.pct, maxLb: lift.maxLb)
        slot.restSeconds = dose.single == nil ? written.restSeconds : MaxDay.restSeconds
        self.init(prescription: slot, loadLb: nil, loadPct: 0, from: from)
        guard let single = dose.single else { return }
        lighter = .init(pct: dose.pct, reps: dose.reps)
        if single == MaxDay.heavy(week: MaxDay.weeks - 1).single { prescription.note = MaxDayText.setsAttempts }
    }
}
