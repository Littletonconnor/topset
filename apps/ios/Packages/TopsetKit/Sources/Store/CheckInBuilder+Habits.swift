import Contracts
import Foundation
import SwiftData
import Training

/// What the lifter did outside the gym up to a week's end: sleep, cardio and
/// body weight, as the coach's read takes them and as its page draws them.
extension CheckInBuilder {
    /// Six weeks: the two that count as now and the four before them.
    static let habitDays = 42

    /// Cardio in the one measure every piece has. Walks are left out: they tire nobody's legs for lifting.
    struct Cardio {
        var pieces: [CoachInput.Cardio] = []
        var measure = WeekProof.Measure.metres
        var isRunning = true
    }

    func cardio(before end: Date) -> Cardio {
        let since = end.addingTimeInterval(-Double(Self.habitDays + 1) * 86_400)
        let all = RunQuery.cardio(in: context, since: since).filter { !$0.isWalk && $0.startedAt < end }
        var cardio = Cardio()
        cardio.isRunning = all.allSatisfy(\.isOnFoot)
        cardio.measure = cardio.isRunning ? .metres : .seconds
        cardio.pieces = all.compactMap { run in
            let amount = cardio.isRunning ? run.metres : run.seconds
            return amount.map { CoachInput.Cardio(localDate: run.localDate, amount: $0) }
        }
        return cardio
    }

    /// Every night the phone holds from the last six weeks, newest first.
    func nights(before end: Date) -> [BodyQuery.Day] {
        let since = end.addingTimeInterval(-Double(Self.habitDays + 1) * 86_400)
        let rows = Diagnostics.attempt { try context.fetch(BodyQuery.recent([.sleepMin], since: since)) } ?? []
        let last = LocalDay.adding(-1, to: LocalDate.string(for: end))
        return BodyQuery.days(.sleepMin, in: rows).filter { $0.localDate <= last }
    }

    /// When to be in bed instead, from the last two weeks' nights; nil when sleep isn't short.
    func bedtime(_ input: CoachInput, nights: [BodyQuery.Day]) -> Bedtime? {
        guard let answer = CoachRead.answers(input).first(where: { $0.kind == .shortSleep }), let from = answer.from,
            let to = answer.to
        else { return nil }
        let first = LocalDay.adding(-WeekProof.nightCount, to: input.weekEnd)
        let starts = SleepStarts.read(defaults)
        let recent = nights.filter { $0.localDate > first }.map { night in
            Bedtime.Night(
                asleep: starts[night.localDate] ?? night.measuredAt.addingTimeInterval(-night.value * 60),
                woke: night.measuredAt)
        }
        return Bedtime(recent, short: to - from)
    }

    /// The days of a week still to do that have more than two sets of a leg
    /// lift; none in a week that runs lighter already.
    func legDays(of program: Program, week: Int) -> [ProgramDay] {
        guard let plan = program.current?.plan, let schedule = program.calendar, week <= schedule.weeks,
            plan.deload?.weeks.contains(week) != true, !schedule.isEasy(week: week)
        else { return [] }
        let span = DateInterval(start: schedule.firstDate(week: week), end: schedule.firstDate(week: week + 1))
        let workouts = Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: span)) } ?? []
        let done = schedule.done(
            week: week, days: plan.days, log: ProgramLog(programID: program.id, workouts: workouts))
        return plan.days.filter { done[$0.dayKey] == nil && !LegsAfterRun.lifts(of: $0).isEmpty }
    }

    /// The pictures behind the week's answer.
    func proof(_ input: CoachInput, _ read: WeekRead, cardio: Cardio) -> WeekProof {
        let first = LocalDay.adding(1 - WeekProof.nightCount, to: input.weekEnd)
        let morning = { (ago: Int) in Calendar.current.date(byAdding: .day, value: -ago, to: read.lastDay) }
        var proof = WeekProof(firstNight: morning(WeekProof.nightCount - 1) ?? read.lastDay, lastNight: read.lastDay)
        proof.sleep = CoachSleep(input)
        proof.isLosing = input.losingOnPurpose
        if proof.sleep != nil {
            let slept = Dictionary(input.nights.map { ($0.localDate, $0.minutes) }) { first, _ in first }
            proof.nights = (0..<WeekProof.nightCount).map { slept[LocalDay.adding($0, to: first)] }
        }
        proof.measure = cardio.measure
        proof.isRunning = cardio.isRunning
        proof.cardio = CoachCardio(input)
        if proof.cardio != nil {
            proof.weeks = (0..<WeekProof.weekCount).reversed().map { ago in
                let last = LocalDay.adding(-7 * ago, to: input.weekEnd)
                let from = LocalDay.adding(-7, to: last)
                let own = input.cardio.filter { $0.localDate > from && $0.localDate <= last }
                return WeekProof.Week(
                    start: morning(7 * ago + 6) ?? read.lastDay, amount: own.map(\.amount).reduce(0, +))
            }
        }
        proof.trail = trail(before: read.end)
        return proof
    }

    /// The last four weeks' weigh-ins against the slow gain that builds muscle.
    private func trail(before end: Date) -> WeightTrailRead? {
        let start = end.addingTimeInterval(-Double(BodyTrend.changeDays) * 86_400)
        let days = BodyQuery.weighIns(since: start, before: end, in: context)
        guard let first = days.last else { return nil }
        let goal = WeightGoal(
            .gain, startLb: first.value, advanced: BlockReviewer(context: context).lifter()?.experience == .advanced,
            at: start)
        return WeightTrailRead(goal, days: days, at: end)
    }
}
