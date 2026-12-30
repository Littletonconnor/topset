import SwiftData

extension SyncService {
    /// An AI's change to today that the server accepted for the lifter reaches the workout already under way, as
    /// one accepted on this phone does. One undone elsewhere leaves it again.
    func applyToRunningWorkout(_ arrived: [SyncEngine.PulledChange]) {
        guard !arrived.isEmpty else { return }
        let context = container.mainContext
        guard let running = WorkoutLog(context: context).activeWorkout() else { return }
        let book = ProgramBook(context: context)
        for change in arrived where running.startedAt < change.arrivedAt {
            guard let program = book.findProgram(change.programID) else { continue }
            if change.isUndone {
                book.takeBackFromRunningWorkout(
                    change.changes, program: program, week: change.week, dayKey: change.dayKey)
            } else {
                book.applyToRunningWorkout(change.changes, program: program, week: change.week, dayKey: change.dayKey)
            }
        }
        Diagnostics.note("changes reached the workout", area: "sync", ["count": .int(arrived.count)])
    }
}
