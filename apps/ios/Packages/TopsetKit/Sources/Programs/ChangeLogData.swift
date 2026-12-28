import Contracts
import Foundation
import Store

/// What the change log shows, worked out once when its data changes rather
/// than on every render (RFC 0008: a tap or the toast timer must not redo
/// this on the main actor).
struct ChangeLogData {
    let active: Program?
    let timeline: [ProgramTimeline.Row]
    let earlier: [Program]
    let waiting: [Proposal]
    let rejected: [ChangeEntry]

    var isEmpty: Bool { active == nil && earlier.isEmpty && waiting.isEmpty && rejected.isEmpty }

    init(programs: [Program], changes: [ChangeEntry], proposals: [Proposal], now: Date = .now) {
        let active = programs.first { $0.status == .active }
        self.active = active
        timeline = active.map { ProgramTimeline(program: $0, entries: changes, now: now).rows } ?? []
        earlier = programs.filter { $0.status != .active && !$0.isOnlyAhead }
            .sorted { ($0.endedAt ?? $0.updatedAt) > ($1.endedAt ?? $1.updatedAt) }
        waiting = proposals.filter { $0.isPending(now: now) }
        rejected = Array(changes.filter { $0.action == .proposalRejected && $0.revertedAt == nil }.prefix(10))
    }

    /// Cheap to compute: changes when anything the log draws could change.
    static func key(programs: [Program], changes: [ChangeEntry], proposals: [Proposal]) -> Int {
        var hasher = Hasher()
        for program in programs {
            hasher.combine(program.id)
            hasher.combine(program.status)
            hasher.combine(program.versions.count)
        }
        for entry in changes {
            hasher.combine(entry.id)
            hasher.combine(entry.revertedAt)
        }
        for proposal in proposals {
            hasher.combine(proposal.id)
            hasher.combine(proposal.status)
        }
        return hasher.finalize()
    }
}
