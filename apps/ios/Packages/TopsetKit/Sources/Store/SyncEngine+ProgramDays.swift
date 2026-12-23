import Contracts
import Foundation
import SwiftData

/// Workouts that were a program's days but came back from the account without
/// saying so. Phones before program days were sent stored every workout as a
/// plain one, so a sign-in brought them back unlinked and the program's weeks
/// looked untouched. A finished workout inside a program's run that carries
/// one of its days' names, as that day was called then, is that day.
extension SyncEngine {
    /// One program by its id.
    func program(id: String) -> Program? {
        var descriptor = FetchDescriptor<Program>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try modelContext.fetch(descriptor) }?.first
    }

    /// Links each finished workout that names no program to the program day
    /// it was, with each lift's slot, and queues it so the account learns it
    /// too. Workouts brought in from other apps stay as they came. Returns
    /// how many were linked.
    @discardableResult
    public func linkProgramDays(now: Date = .now) -> Int {
        linkedProgramDays = true
        let programs = (Diagnostics.attempt { try modelContext.fetch(FetchDescriptor<Program>()) } ?? []).sorted(
            by: Self.linkOrder)
        guard let earliest = programs.map(\.startedOn).min() else { return 0 }
        let completed = Workout.Status.completed.rawValue
        let unlinked = FetchDescriptor<Workout>(
            predicate: #Predicate {
                $0.programID == nil && $0.importID == nil && $0.statusRaw == completed && $0.localDate >= earliest
            })
        var linked = 0
        for workout in Diagnostics.attempt({ try modelContext.fetch(unlinked) }) ?? [] {
            guard let match = Self.programDay(of: workout, in: programs) else { continue }
            workout.programID = match.program.id
            workout.dayKey = match.day.dayKey
            Self.fillSlots(of: workout, from: match.day)
            workout.touch(at: now)
            Outbox.enqueue(.putSession, recordID: workout.id, in: modelContext, at: now)
            linked += 1
        }
        if linked > 0 {
            save()
            Diagnostics.note("program days linked", area: "sync", ["workouts": .int(linked)])
        }
        return linked
    }

    /// Links them the first time this launch asks; 0 after that.
    func linkProgramDaysOnce() -> Int {
        linkedProgramDays ? 0 : linkProgramDays()
    }

    /// The running program first, then the most recently started.
    private static func linkOrder(_ first: Program, _ second: Program) -> Bool {
        if (first.status == .active) != (second.status == .active) { return first.status == .active }
        return first.startedOn > second.startedOn
    }

    /// The program and day a workout was: one whose run holds its date and
    /// that has a day by its name, in the version live then or any other.
    static func programDay(of workout: Workout, in programs: [Program]) -> (program: Program, day: ProgramDay)? {
        for program in programs where runs(program, on: workout) {
            let live = program.versions.filter { $0.createdAt <= workout.startedAt }.max { $0.number < $1.number }
            let others = program.versions.filter { $0.id != live?.id }.sorted { $0.number > $1.number }
            let order = (live.map { [$0] } ?? []) + others
            for version in order {
                guard let day = version.plan.days.first(where: { $0.name == workout.name }) else { continue }
                return (program: program, day: day)
            }
        }
        return nil
    }

    /// The workout falls on or after the program's first day, and before it
    /// ended for one that is no longer running.
    private static func runs(_ program: Program, on workout: Workout) -> Bool {
        guard workout.localDate >= program.startedOn else { return false }
        if program.status == .active { return true }
        guard let ended = program.endedAt else { return false }
        return workout.startedAt <= ended
    }

    /// Gives each lift the slot of the day's prescription for the same
    /// exercise, each slot once, so the program's ramp reads it as done.
    static func fillSlots(of workout: Workout, from day: ProgramDay) {
        var free = day.prescriptions
        for lift in workout.orderedExercises where lift.slotKey == nil {
            guard let index = free.firstIndex(where: { $0.exerciseID == lift.exerciseID }) else { continue }
            lift.slotKey = free.remove(at: index).slotKey
        }
    }
}
