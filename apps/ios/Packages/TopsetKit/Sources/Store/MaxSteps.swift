import Contracts
import Foundation
import SwiftData
import Training

/// What a program's maxes do after the weeks they held for, waiting for the lifter's yes.
public struct MaxSteps: Hashable, Sendable, Identifiable {
    public struct Lift: Hashable, Sendable, Identifiable {
        /// A catalog slug.
        public let id: String
        public let step: MaxStep

        public init(id: String, step: MaxStep) {
            self.id = id
            self.step = step
        }
    }

    public let programID: String
    /// The last week of the stretch it answers.
    public let after: Int
    /// The first week the new maxes run, for the picture; the same stretch again in the program's last week.
    public let from: Int
    /// How many weeks they hold for.
    public let weeks: Int
    /// The ones that move first, in the program's order.
    public let lifts: [Lift]

    public init(programID: String, after: Int, from: Int, weeks: Int, lifts: [Lift]) {
        self.programID = programID
        self.after = after
        self.from = from
        self.weeks = weeks
        self.lifts = lifts
    }

    public var id: String { "\(programID)/\(after)" }

    /// The lift the title and the picture are about: the first to go up, else the first that moves.
    public var lead: Lift? { lifts.first { $0.step.to > $0.step.from } ?? lifts.first }

    public static let answeredKey = "maxSteps.answered"

    /// Leaves the maxes as they are until the next stretch is over.
    public func keepAsIs(_ defaults: UserDefaults = .standard) {
        defaults.set(id, forKey: Self.answeredKey)
        Diagnostics.note("lift maxes kept", area: "programs", ["week": .int(after)])
    }

    /// The step waiting now, read on a context of its own off the main actor.
    @concurrent
    public static func due(in container: ModelContainer, at date: Date) async -> MaxSteps? {
        read(ModelContext(container), at: date)
    }

    nonisolated static func read(
        _ context: ModelContext, at date: Date, defaults: UserDefaults = .standard
    ) -> MaxSteps? {
        // The cheap tests first: most programs have no percent in them.
        guard let program = BlockReviewer(context: context).activeProgram(), let plan = program.current?.plan,
            case let lifts = plan.percentLifts, !lifts.isEmpty, let calendar = program.calendar,
            calendar.hasStarted(now: date), !calendar.isStopped(on: date)
        else { return nil }
        let reader = Reader(program: program, plan: plan, calendar: calendar, context: context)
        let stretches = PercentStretch.all(in: plan)
        guard let index = reader.over(stretches, at: date) else { return nil }
        let stretch = stretches[index]
        let next = stretches.indices.contains(index + 1) ? stretches[index + 1] : stretch
        guard defaults.string(forKey: answeredKey) != "\(program.id)/\(stretch.weeks.upperBound)" else { return nil }
        let before = index > 0 ? stretches[index - 1] : nil
        let done = reader.sessions(
            in: (before?.weeks.lowerBound ?? stretch.weeks.lowerBound)...stretch.weeks.upperBound)
        let steps = lifts.compactMap { reader.step($0, done: done[$0] ?? [], stretch: stretch, before: before) }
        guard steps.contains(where: { $0.step.to != $0.step.from }) else { return nil }
        let moving = steps.filter { $0.step.to != $0.step.from }
        return MaxSteps(
            programID: program.id, after: stretch.weeks.upperBound, from: next.weeks.lowerBound,
            weeks: next.weeks.count, lifts: moving + steps.filter { $0.step.to == $0.step.from })
    }

    /// Reads one program's percent workouts.
    private struct Reader {
        let program: Program
        let plan: ProgramSpec
        let calendar: ProgramCalendar
        let context: ModelContext

        /// The last stretch that is over: its weeks have passed, or every workout of its last week is done.
        func over(_ stretches: [PercentStretch], at date: Date) -> Int? {
            let week = calendar.week(of: date)
            let passed = stretches.lastIndex { $0.weeks.upperBound < week }
            guard let now = stretches.firstIndex(where: { $0.weeks.upperBound == week }) else { return passed }
            let log = ProgramLog(programID: program.id, workouts: workouts(in: week...week))
            let done = calendar.done(week: week, days: plan.days, log: log)
            return plan.days.allSatisfy { done[$0.dayKey] != nil } ? now : passed
        }

        func workouts(in weeks: ClosedRange<Int>) -> [Workout] {
            let span = DateInterval(
                start: calendar.firstDate(week: weeks.lowerBound),
                end: calendar.lastDate(week: weeks.upperBound).addingTimeInterval(86_400))
            return (Diagnostics.attempt { try context.fetch(WorkoutQuery.completed(in: span)) } ?? [])
                .filter { $0.programID == program.id }
        }

        /// Each lift's workouts at a percent of a max. Lighter days ask for less, so they say nothing.
        func sessions(in weeks: ClosedRange<Int>) -> [String: [MaxStep.Session]] {
            var found: [String: [MaxStep.Session]] = [:]
            for workout in workouts(in: weeks) where !workout.deload {
                for lift in workout.exercises where lift.isJudged {
                    guard let max = lift.maxLb, let load = lift.targetLoadLb, let reps = lift.repsMin else { continue }
                    found[lift.exerciseID, default: []].append(
                        MaxStep.Session(
                            week: calendar.week(of: workout.startedAt), maxLb: max, loadLb: load, reps: Int(reps),
                            sets: lift.orderedSets.filter(\.isLogged).counted, planned: Self.planned(lift)))
                }
            }
            return found
        }

        /// What each working set asked for, on a lift done set by set.
        private static func planned(_ lift: WorkoutExercise) -> [MaxStep.Session.Planned] {
            lift.orderedSets.filter { $0.isLogged && $0.type != .warmup }.compactMap { set in
                guard let load = set.plannedLoadLb, let reps = set.ownReps else { return nil }
                return .init(loadLb: load, reps: Int(reps.min))
            }
        }

        /// Nil for a lift with no max, not trained, or whose max the lifter already changed since.
        func step(_ lift: String, done: [MaxStep.Session], stretch: PercentStretch, before: PercentStretch?) -> Lift? {
            let sessions = done.filter { stretch.weeks.contains($0.week) }
            guard let max = plan.maxLb(of: lift), let heaviest = plan.heaviestWeek(of: lift, in: stretch),
                let exercise = Catalog.exercise(lift),
                let last = sessions.max(by: { $0.week < $1.week }), abs(last.maxLb - max) < 0.5
            else { return nil }
            return Lift(
                id: lift,
                step: MaxStep(
                    maxLb: max, size: LifterMax.size(exercise), sessions: sessions, heaviest: heaviest,
                    before: before.map { earlier in done.filter { earlier.weeks.contains($0.week) } } ?? []))
        }
    }
}

extension ProgramBook {
    /// The lead lift's weights over the weeks its new max holds for.
    public func weeks(on steps: MaxSteps) -> [ProgramSpec.PercentWeek] {
        guard let lead = steps.lead, let plan = findProgram(steps.programID)?.current?.plan else { return [] }
        return plan.percentWeeks(
            of: lead.id, in: steps.from, maxLb: lead.step.to, gym: Profile(context: context).gym)
    }

    /// Runs the next weeks on the new maxes, as one change in the change log.
    ///
    /// False when the program has changed since, so the steps no longer fit it.
    @discardableResult
    public func take(_ steps: MaxSteps, at date: Date = .now) -> Bool {
        let moving = steps.lifts.filter { $0.step.to != $0.step.from }
        guard let program = findProgram(steps.programID), program.status == .active, let plan = program.current?.plan,
            moving.allSatisfy({ plan.maxLb(of: $0.id) == $0.step.from })
        else { return false }
        let next = moving.reduce(plan) { $0.settingMax($1.step.to, of: $1.id) }
        let words = moving.map { MaxText.moved($0.id, from: $0.step.from, to: $0.step.to) }.joined(separator: ", ")
        writeVersion(VersionDraft(plan: next, summary: words), to: program, by: .you, at: date)
        Diagnostics.note("lift maxes moved", area: "programs", ["lifts": .int(moving.count)])
        return true
    }
}
