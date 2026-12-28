import Contracts
import Foundation
import SwiftData
import Training

/// The coach's read of a finished week: what the log says about each lift,
/// the body weight, the effort and the rest, and the first answer this program has a fix for.
extension CheckInBuilder {
    /// Weeks of a program before there is enough to judge.
    static let coachWeeks = 3
    /// Effort and rest are read over the last two weeks.
    private static let recentWeeks = 2
    /// A weigh-in older than this says nothing about the lifter's weight now.
    private static let weighInDays = 14
    private static let secondsPerRep = 3.0
    /// Shorter is a set logged late, longer is a break: neither is a rest.
    private static let restSeconds = 20.0...900

    /// Puts the coach's answer on a finished week: the one thing to change
    /// with its fix, else a bigger question, else the week's other suggestion, else
    /// body weight, else, when a lift went up and every workout was done, that nothing needs changing.
    /// - Parameter log: the program's lifts, and what the week's other suggestion reads, which the coach reads too.
    func answer(
        _ checkIn: inout WeeklyCheckIn, _ read: WeekRead, from log: (slots: [ReviewSlot], signals: CheckInInput),
        at date: Date
    ) {
        // The weeks to a max day are planned to the day: nothing here to change until it is over.
        guard MaxDayRun.current(defaults, at: date) == nil else { return }
        let (slots, signals) = log
        guard read.week >= Self.coachWeeks else {
            suggest(&checkIn, read, signals, at: date)
            return
        }
        let nights = nights(before: read.end)
        let cardio = cardio(before: read.end)
        var input = coachInput(read, slots: slots, signals: signals, at: date)
        input.nights = nights.map { .init(localDate: $0.localDate, minutes: $0.value) }
        input.cardio = cardio.pieces
        checkIn.advice = advice(input, read, slots: slots, bedtime: bedtime(input, nights: nights))
        if checkIn.advice == nil {
            suggest(&checkIn, read, signals, at: date)
            if checkIn.suggestion == nil, checkIn.change?.isTraining != true, !checkIn.asksWhatsNext,
                checkIn.daysDone >= checkIn.daysPlanned
            {
                checkIn.steady = CoachSteady(input)
            }
        }
        if checkIn.advice != nil { checkIn.proof = proof(input, read, cardio: cardio) }
    }

    private func suggest(_ checkIn: inout WeeklyCheckIn, _ read: WeekRead, _ signals: CheckInInput, at date: Date) {
        checkIn.change = change(after: read, at: date)
        guard checkIn.change == nil else { return }
        checkIn.suggestion = Self.suggestion(signals)
        if checkIn.suggestion == nil { checkIn.change = weightChange(at: date) }
    }

    /// One thing to change a week. More sets come only from the coach's read, once effort and rest are fine.
    private static func suggestion(_ signals: CheckInInput) -> CheckInHighlight? {
        CheckInHighlights.of(signals).all.first { $0.action != nil && $0.kind != .muscleAdd }
    }

    /// The answer and its fix, or nil: nothing wrong, or nothing here to fix it with.
    private func advice(
        _ input: CoachInput, _ read: WeekRead, slots: [ReviewSlot], bedtime: Bedtime?
    ) -> CoachAdvice? {
        let lighter = read.plan.deload?.weeks ?? []
        var fixer = CoachFixer(
            plan: read.plan, fit: .init(athlete: BlockReviewer(context: context).lifter()), slots: slots,
            lighterSoon: lighter.contains(read.week + 1) || lighter.contains(read.week + 2))
        fixer.bedtime = bedtime
        fixer.legDays = legDays(of: read.program, week: read.week + 1)
        return CoachRead.answers(input).lazy.compactMap { answer in
            fixer.fix(for: answer).map { CoachAdvice(answer, fix: $0) }
        }.first
    }

    /// What the log says about the lifting, the body weight and what the lifter said to earlier answers.
    private func coachInput(
        _ read: WeekRead, slots: [ReviewSlot], signals: CheckInInput, at date: Date
    ) -> CoachInput {
        let athlete = BlockReviewer(context: context).lifter()
        let memory = CoachMemory.read(defaults)
        var input = CoachInput(goal: read.program.goal, weekEnd: LocalDate.string(for: read.lastDay))
        input.limits = Self.limits(athlete?.limits ?? [], in: read.plan)
        input.missed = Self.missed(in: read.plan)
        input.gaps = CoachFixer.gaps(in: read.plan, for: ReadyProgram.Input(athlete: athlete).experience)
        input.focus = read.plan.focus.compactMap { Muscle(rawValue: $0)?.group }
        input.weight = weight(before: read.end)
        input.losingOnPurpose = WeightGoal.running(defaults, at: date)?.direction == .lose
        // A lift that hurt is light on purpose, not stuck.
        let sore = SoreLift.resting(defaults)
        input.lifts = lifts(read, slots: slots).filter { !sore.contains($0.exerciseId) }
        input.muscles = signals.muscles
        input.ratingShifts = signals.ratingShifts
        input.weeksLeft = signals.weeksLeft
        // Muscles giving up sets on purpose, and the ones getting them, are left alone until it is over.
        let bringUp = BringUpRun.current(for: read.program, defaults: defaults)
        input.waiting = memory.waiting(at: date) + (bringUp?.moved ?? [])
        input.declined = memory.declined(programID: read.program.id, at: date)
        return input
    }

    /// The program's lifts that one of the lifter's limits points away from.
    static func limits(_ limits: [TrainingLimit], in plan: ProgramSpec) -> [CoachInput.Limit] {
        var seen: Set<String> = []
        return plan.days.flatMap(\.prescriptions).compactMap { slot in
            guard let pattern = Catalog.exercise(slot.exerciseID)?.movementPattern,
                let limit = limits.first(where: { limit in
                    LimitRules.rule(area: limit.area, note: limit.note)?.patterns.contains(pattern) ?? false
                }), seen.insert(slot.exerciseID).inserted
            else { return nil }
            return CoachInput.Limit(slotKey: slot.slotKey, exerciseId: slot.exerciseID, area: limit.area)
        }
    }

    /// The muscles the program is meant to bring up that none of its lifts trains directly.
    static func missed(in plan: ProgramSpec) -> [Muscle] {
        let trained = Set(
            plan.days.flatMap(\.prescriptions).flatMap { Catalog.exercise($0.exerciseID)?.primaryMuscles ?? [] })
        return plan.focus.filter { !trained.contains($0) }.compactMap(Muscle.init(rawValue:))
    }

    /// The body weight trend up to the week's end; nil without a recent weigh-in and one 4 weeks before.
    private func weight(before end: Date) -> CoachInput.Weight? {
        let since = end.addingTimeInterval(-Double(BodyTrend.changeDays + Self.weighInDays * 2) * 86_400)
        let rows = Diagnostics.attempt { try context.fetch(BodyQuery.recent([.bodyweightLb], since: since)) } ?? []
        let days = BodyQuery.days(.bodyweightLb, in: rows.filter { $0.measuredAt < end })
        let oldest = LocalDate.string(for: end.addingTimeInterval(-Double(Self.weighInDays) * 86_400))
        guard let trend = BodyQuery.trend(days), let change = trend.change4w, trend.latest.localDate >= oldest
        else { return nil }
        return CoachInput.Weight(nowLb: trend.average7d, changeLb: change)
    }

    /// Each of the program's lifts once: its sessions, and how hard and how rested its last two weeks were.
    private func lifts(_ read: WeekRead, slots: [ReviewSlot]) -> [CoachInput.Lift] {
        let recent = read.schedule.firstDate(week: max(1, read.week - Self.recentWeeks + 1))
        let since = LocalDate.string(for: recent)
        let rests = rests(from: recent, to: read.end)
        // A program that builds its own effort, or trains for strength, stops short on purpose.
        let holdsBack = read.plan.ramp || read.program.goal == .strength
        var seen: Set<String> = []
        return slots.compactMap { slot in
            guard seen.insert(slot.exerciseId).inserted else { return nil }
            let own = slots.filter { $0.exerciseId == slot.exerciseId }
            let sessions = slot.history.filter { !$0.deload }
            return CoachInput.Lift(
                slotKey: slot.slotKey, exerciseId: slot.exerciseId, group: slot.group,
                compound: slot.mechanic == .compound, points: sessions.compactMap { Self.point($0, of: slot) },
                rpes: sessions.filter { $0.localDate >= since }.flatMap(\.sets).filter(\.type.isWork).compactMap(\.rpe),
                restsS: rests[slot.exerciseId] ?? [],
                easy: !holdsBack && own.contains { ($0.rpe?.max ?? 0) < CoachFixer.effort.min })
        }
    }

    /// A session's best set, as its estimated max and the set itself.
    private static func point(_ session: Exposure, of slot: ReviewSlot) -> CoachInput.Point? {
        let work = session.sets.filter(\.type.isWork)
        guard let best = E1RM.best(work, tracking: slot.exercise.tracking, loadingType: slot.exercise.loadingType),
            let reps = work[best.setIndex].reps
        else { return nil }
        return CoachInput.Point(
            localDate: session.localDate, e1rmLb: best.e1rmLb,
            set: GoalSet(loadLb: work[best.setIndex].loadLb ?? 0, reps: reps))
    }

    /// Seconds of rest before each working set after the first, by lift: the
    /// time since the set before it, less the set itself. Supersets, drop sets
    /// and rest-pause rest differently on purpose, so they are left out.
    private func rests(from start: Date, to end: Date) -> [String: [Double]] {
        var descriptor = WorkoutQuery.sets(in: DateInterval(start: start, end: max(start, end)))
        descriptor.relationshipKeyPathsForPrefetching = [\.exercise]
        let sets = Diagnostics.attempt { try context.fetch(descriptor) } ?? []
        var rests: [String: [Double]] = [:]
        for (_, own) in Dictionary(grouping: sets, by: { $0.exercise?.persistentModelID }) {
            guard let exercise = own.first?.exercise, exercise.superset == nil, exercise.style == nil else { continue }
            let work = own.filter(\.type.isWork).compactMap { set in
                set.completedAt.map { (at: $0, lasted: Double(set.reps ?? 0) * Self.secondsPerRep) }
            }.sorted { $0.at < $1.at }
            for (before, after) in zip(work, work.dropFirst()) {
                let rest = after.at.timeIntervalSince(before.at) - after.lasted
                if Self.restSeconds.contains(rest) { rests[exercise.exerciseID, default: []].append(rest) }
            }
        }
        return rests
    }
}
