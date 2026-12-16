import Contracts
import Foundation
import SwiftData

extension ProgramBuilder {
    /// Build it for me as the sheet runs it: the lifts the lifter already logs
    /// read on a context of its own, then the build, off the main actor, so
    /// the Build it tap never fetches or builds on the main thread. The
    /// familiar lifts count only when the block keeps the main lifts.
    public static func plan(in container: ModelContainer, input: Input, keepLifts: Bool) async -> ProgramSpec? {
        await Task.detached(priority: .userInitiated) {
            build(withFamiliar: input, keepLifts: keepLifts, in: ModelContext(container))
        }.value
    }

    /// The read and the build that `plan(in:input:keepLifts:)` runs, on the context given.
    public static func build(withFamiliar input: Input, keepLifts: Bool, in context: ModelContext) -> ProgramSpec? {
        var input = input
        if keepLifts { input.familiar = Set(ExerciseStatsQuery.nextLoads(for: candidateIDs, in: context).keys) }
        return build(input)
    }
}
