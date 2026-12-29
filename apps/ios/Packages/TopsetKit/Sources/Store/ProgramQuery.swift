import Foundation
import SwiftData

/// Reads of programs, drafts and the change log, for @Query on screens.
public enum ProgramQuery {
    /// Every program, newest first: the active one, past ones, ended ones.
    public static func all() -> FetchDescriptor<Program> {
        FetchDescriptor<Program>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
    }

    /// The program the lifter is on, with its versions in the same read: `current` looks at every one, and a program
    /// changed twenty times would otherwise be twenty more reads. For a read of its own, not for @Query, which reads
    /// again at each save.
    public static func active() -> FetchDescriptor<Program> {
        let active = Program.Status.active.rawValue
        var descriptor = FetchDescriptor<Program>(
            predicate: #Predicate { $0.statusRaw == active },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        descriptor.relationshipKeyPathsForPrefetching = [\.versions]
        return descriptor
    }

    /// The version made last, of any program: one row that moves whenever a plan changes, so a screen can tell
    /// without reading every version of every program.
    public static func newestVersion() -> FetchDescriptor<ProgramVersion> {
        var descriptor = FetchDescriptor<ProgramVersion>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return descriptor
    }

    /// The changes made for one week only that still stand.
    public static func standingOverrides() -> FetchDescriptor<SessionOverride> {
        FetchDescriptor<SessionOverride>(predicate: #Predicate { $0.deletedAt == nil })
    }

    /// Drafts waiting for the lifter, newest first. Ones past their date are
    /// filtered on screen with `isPending(now:)`.
    public static func pendingProposals() -> FetchDescriptor<Proposal> {
        let pending = "pending"
        return FetchDescriptor<Proposal>(
            predicate: #Predicate { $0.statusRaw == pending },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
    }

    /// The change log, newest first.
    public static func changes(limit: Int = 200) -> FetchDescriptor<ChangeEntry> {
        var descriptor = FetchDescriptor<ChangeEntry>(sortBy: [SortDescriptor(\.at, order: .reverse)])
        descriptor.fetchLimit = limit
        return descriptor
    }
}
