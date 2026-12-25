import Contracts
import Foundation
import Training

extension ProgramBook {
    /// Puts the easier lift in every slot the sore one holds, from now on.
    @discardableResult
    func standIn(
        for lift: inout SoreLift, in program: Program, fromWeek: Int? = nil, at date: Date
    ) -> ChangeEntry? {
        let id = lift.id
        guard let plan = program.current?.plan, let instead = lift.insteadID.flatMap(Catalog.exercise)
        else { return nil }
        let slots = plan.days.flatMap(\.prescriptions).filter { $0.exerciseID == id }
        let changes = slots.map { Self.swap($0.slotKey, to: instead, reps: $0.reps, startingLb: nil) }
        guard !changes.isEmpty, let edited = Diagnostics.attempt({ try plan.applying(changes) }),
            let version = save(edited, to: program, fromWeek: fromWeek, at: date)
        else { return nil }
        lift.programID = program.id
        lift.slots = slots.map { SoreLift.Slot(key: $0.slotKey, reps: $0.reps, loadLb: $0.target.loadLb) }
        return entry(creating: version, of: program)
    }

    /// Brings a lift back: into the slots it left that its stand-in still
    /// holds, and lighter for its first workouts.
    public func bringBack(_ id: String, defaults: UserDefaults = .standard, at date: Date = .now) {
        guard var lift = SoreLift.find(id, defaults: defaults) else { return }
        lift.backAt = date
        if let program = lift.programID.flatMap(findProgram), let plan = program.current?.plan,
            let exercise = Catalog.exercise(id)
        {
            let held = Set(
                plan.days.flatMap(\.prescriptions).filter { $0.exerciseID == lift.insteadID }.map(\.slotKey))
            let changes = lift.slots.filter { held.contains($0.key) }
                .map { Self.swap($0.key, to: exercise, reps: $0.reps, startingLb: $0.loadLb) }
            if !changes.isEmpty, let edited = Diagnostics.attempt({ try plan.applying(changes) }) {
                save(edited, to: program, at: date)
            }
        }
        lift.save(defaults, at: date)
        Diagnostics.note("sore lift brought back", area: "workout", ["times": .int(lift.times)])
    }
}
