import Foundation
import SwiftData

/// Reads of programs, drafts and the change log, for @Query on screens.
public enum ProgramQuery {
    /// Every program, newest first: the active one, past ones, ended ones.
    public static func all() -> FetchDescriptor<Program> {
        FetchDescriptor<Program>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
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
