import Contracts
import Foundation
import SwiftData
import Training

/// Bringing up a muscle in the running program, and going back to even.
extension ProgramBook {
    /// Moves the sets, from the next workout on.
    public func start(_ run: BringUpRun, in program: Program, defaults: UserDefaults = .standard) {
        run.save(defaults)
        save(run.after, to: program, at: run.startedAt)
        Diagnostics.note("bring up started", area: "programs", ["muscles": .int(run.muscles.count)])
    }

    /// Gives every muscle its sets back, from the next workout on.
    public func backToEven(
        _ run: BringUpRun, in program: Program, defaults: UserDefaults = .standard, at date: Date = .now
    ) {
        guard let plan = program.current?.plan else { return }
        defaults.removeObject(forKey: BringUpRun.key)
        save(run.even(plan), to: program, at: date)
        Diagnostics.note("bring up ended", area: "programs", ["week": .int(run.week(at: date))])
    }
}
