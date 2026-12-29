import Contracts
import Foundation
import SwiftData
import Training

/// Going back to the number of sets a muscle did best on.
extension ProgramBook {
    /// Moves the muscle's sets from next week on. False when the program has
    /// changed since and the number no longer fits it.
    @discardableResult
    public func goBack(
        to find: OwnSetsFind, defaults: UserDefaults = .standard, at date: Date = .now
    ) -> Bool {
        pick(find.change, inPlaceOf: find, defaults: defaults, at: date)
    }

    /// The same with a number of the lifter's own: `change` is how many sets a week more, or fewer.
    public func pick(
        _ change: Int, inPlaceOf find: OwnSetsFind, defaults: UserDefaults = .standard, at date: Date = .now
    ) -> Bool {
        guard let program = activeProgram(), program.id == find.programID,
            program.current.flatMap({ OwnSetsFind.sets(find.group, in: $0.plan) }) == find.planned,
            let entry = changeSets(find.group, by: change, in: program, at: date)
        else {
            Diagnostics.note("own sets no longer fit", area: "coach")
            return false
        }
        let verdict = change == find.change ? find.verdict : nil
        answer(find, defaults: defaults, at: date) {
            $0.taken = .init(
                programID: program.id, group: find.group, sets: find.best.sets + change - find.change,
                verdict: verdict, at: date, entryID: entry.id)
        }
        Diagnostics.note("own sets taken", area: "coach", ["kind": .name(verdict?.rawValue ?? "picked")])
        return true
    }

    /// Not now: the muscle is left alone for 12 weeks.
    public func turnDown(_ find: OwnSetsFind, defaults: UserDefaults = .standard, at date: Date = .now) {
        answer(find, defaults: defaults, at: date) { _ in }
        Diagnostics.note("own sets turned down", area: "coach", ["kind": .name(find.verdict.rawValue)])
    }

    private func answer(
        _ find: OwnSetsFind, defaults: UserDefaults, at date: Date, change: (inout OwnSetsMemory) -> Void
    ) {
        var memory = OwnSetsMemory.read(defaults)
        memory.answered[find.group.rawValue] = date
        change(&memory)
        memory.save(defaults, at: date)
    }

    /// The change just made to a program, while undoing it puts back exactly what it changed.
    public func ownSetsTaken(
        in program: Program, defaults: UserDefaults = .standard, at date: Date = .now
    ) -> OwnSetsMemory.Taken? {
        guard let taken = OwnSetsMemory.news(for: program.id, defaults: defaults, at: date),
            let entry = change(taken.entryID), entry.isUndoable, entry.afterVersion == program.current?.number
        else { return nil }
        return taken
    }

    public func undo(_ taken: OwnSetsMemory.Taken, defaults: UserDefaults = .standard, at date: Date = .now) {
        guard let entry = change(taken.entryID) else { return }
        undo(entry, at: date)
        var memory = OwnSetsMemory.read(defaults)
        memory.taken = nil
        memory.save(defaults, at: date)
        Diagnostics.note("own sets undone", area: "coach", ["kind": .name(taken.verdict?.rawValue ?? "picked")])
    }

    private func change(_ id: String) -> ChangeEntry? {
        var descriptor = FetchDescriptor<ChangeEntry>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return Diagnostics.attempt { try context.fetch(descriptor) }?.first
    }
}

extension BlockReviewer {
    /// A program's plan with a muscle's weekly sets moved by `change`, spread over its lifts.
    func plan(_ program: Program, moving group: MuscleGroup, by change: Int) -> ProgramSpec? {
        guard let plan = program.current?.plan else { return nil }
        let chain = sameName(as: program)
        let slots = plan.days.flatMap { day in
            day.prescriptions.compactMap { reviewSlot($0, day: day, chain: chain, history: []) }
        }
        let edits = CheckInSignals.edits(slots, group: group, change: change).map(BlockCheckIn.op)
        return Diagnostics.attempt { try plan.applying(edits) }
    }
}
