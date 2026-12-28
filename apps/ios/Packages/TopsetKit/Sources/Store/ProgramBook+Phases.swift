import Contracts
import Foundation
import SwiftData

/// The phases of a longer program. The first runs, and each later one waits
/// and starts the day after the one before it ends, on whatever day that comes
/// to be.
extension ProgramBook {
    /// Every phase of the program, itself included, in order; empty for a program with one.
    public func phases(of program: Program) -> [Program] { context.phases(of: program) }

    /// Keeps a draft's later phases as programs that wait, after its first.
    func addPhases(_ spec: ProgramSpec, after first: Program, by author: Authorship, at date: Date) {
        let phases = spec.phases
        guard phases.count > 1 else { return }
        for (index, phase) in phases.enumerated() {
            let place = ProgramPhase(seriesID: first.id, number: index + 1, of: phases.count, name: phase.name)
            guard index > 0 else {
                first.phase = place
                continue
            }
            // Its maxes are filled when it starts, from what the phases before it made of them.
            var plan = spec.program(of: phase)
            plan.days = PlanKeys.assigningKeys(plan.days)
            let program = Program(
                name: spec.name, goal: first.goal, origin: author.name, startedOn: first.startedOn, at: date)
            program.status = .waiting
            program.phase = place
            context.insert(program)
            let version = ProgramVersion(
                number: 1, plan: plan, authorName: author.name, summary: "Built \(phase.name)",
                proposalID: author.proposalID, at: date)
            version.program = program
            context.insert(version)
            upload(program, at: date)
        }
        relinkPhases(after: first, at: date)
        Diagnostics.note("phases added", area: "programs", ["phases": .int(phases.count)])
    }

    /// Puts each waiting phase's first day after the last day of the one before
    /// it: time off, a new start day or a week more moves them all.
    func relinkPhases(after program: Program, at date: Date) {
        var before = program
        for phase in context.laterPhases(of: program) where phase.status == .waiting {
            guard let schedule = before.calendar,
                let first = Calendar.current.date(byAdding: .day, value: 1, to: schedule.lastDate(week: schedule.weeks))
            else { return }
            let day = LocalDate.string(for: first)
            if phase.startedOn != day {
                phase.startedOn = day
                phase.updatedAt = date
                upload(phase, at: date)
            }
            before = phase
        }
    }

    /// Stops the phases that wait for a program: they start only after it.
    func stopLaterPhases(of program: Program, at date: Date) {
        for phase in context.laterPhases(of: program) where phase.status == .waiting {
            // It ends before its first day, which is how a phase that never ran is told from one that did.
            markStopped(phase, at: min(date, phase.calendar?.firstDay.addingTimeInterval(-1) ?? date))
        }
    }

    /// The phases after a program that starts or picks up again wait for it once more.
    func waitLaterPhases(of program: Program, at date: Date) {
        for phase in context.laterPhases(of: program) where phase.status != .waiting {
            phase.status = .waiting
            phase.endedAt = nil
            phase.resumes = []
            phase.updatedAt = date
            upload(phase, at: date)
        }
        relinkPhases(after: program, at: date)
    }

    /// Gives a phase the maxes the one before it ended on, so its percents are of today's strength.
    func carryMaxes(from before: Program, to phase: Program, at date: Date) {
        guard let plan = phase.current?.plan, !plan.percentLifts.isEmpty else { return }
        let known = before.current?.plan.maxes ?? [:]
        let maxes = fillingMaxes(known.reduce(plan) { $0.settingMax($1.value, of: $1.key) }, at: date).maxes
        let moved = plan.percentLifts.compactMap { lift in
            maxes[lift].flatMap { $0 == plan.maxLb(of: lift) ? nil : (lift: lift, max: $0) }
        }
        guard !moved.isEmpty else { return }
        let words = moved.map { MaxText.moved($0.lift, from: plan.maxLb(of: $0.lift), to: $0.max) }
        writeVersion(
            VersionDraft(
                plan: moved.reduce(plan) { $0.settingMax($1.max, of: $1.lift) }, fromWeek: 1,
                summary: words.joined(separator: ", ")), to: phase, by: .you, at: date)
    }

    /// Every phase goes by the program's name.
    func nameAlike(_ program: Program, at date: Date) {
        for phase in context.phases(of: program) where phase.name != program.name {
            phase.name = program.name
            phase.updatedAt = date
            upload(phase, at: date)
        }
    }

    /// What deleting a program does to its phases. One that waits is taken out
    /// and the rest close up; with one that ran go those that only follow it.
    func closeUpPhases(deleting program: Program, at date: Date) {
        if program.status != .waiting {
            for phase in context.laterPhases(of: program) where phase.status == .waiting || phase.neverRan {
                Outbox.enqueue(.deleteProgram, recordID: phase.id, in: context, at: date)
                context.delete(phase)
            }
            return
        }
        let left = context.phases(of: program).filter { $0.id != program.id }
        for (index, phase) in left.enumerated() {
            guard let old = phase.phase else { continue }
            phase.phase =
                left.count == 1
                ? nil : ProgramPhase(seriesID: old.seriesID, number: index + 1, of: left.count, name: old.name)
            phase.updatedAt = date
            upload(phase, at: date)
        }
        if let running = left.last(where: { $0.status == .active }) ?? left.first {
            relinkPhases(after: running, at: date)
        }
    }
}
