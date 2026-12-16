import DesignSystem
import Foundation
import Store
import SwiftUI

/// The change log's rows and words.
extension ChangeLogScreen {
    /// Before any program: what will show up here, and the ways to get one,
    /// Topset building it first.
    @ViewBuilder var empty: some View {
        if let onStart {
            EmptyCard(
                systemImage: "clock.arrow.circlepath", title: "Start a program",
                message: "Every program change lands here with who made it. Undo any of them."
            ) {
                CardButton("Build it for me", systemImage: "wand.and.stars") { onStart(.forMe) }
                CardButton("Build it yourself", .gray, systemImage: "square.and.pencil") { onStart(.build) }
                CardButton("Ask your AI", .gray, systemImage: "sparkles") { onStart(.ask) }
            }
        } else {
            ContentUnavailableView(
                "No versions yet", systemImage: "clock.arrow.circlepath",
                description: Text("Every program change lands here with who made it. Undo any of them."))
        }
    }

    func waitingRow(_ proposal: Proposal) -> some View {
        ProposalCard(
            .full, author: proposal.authorName, kind: proposal.cardKind, title: proposal.cardTitle,
            meta: proposal.cardMeta,
            time: ProgramTimeline.when(proposal.createdAt, now: .now, calendar: .current)
        ) {
            onReview?(proposal.id)
        }
    }

    func earlierDetail(_ program: Program) -> String {
        let versions = program.versions.count == 1 ? "1 version" : "\(program.versions.count) versions"
        guard let ended = program.endedAt else { return versions }
        return "Ended \(ended.formatted(.dateTime.month(.abbreviated).day())) · \(versions)"
    }

    func dialogTitle(_ entry: ChangeEntry) -> String {
        entry.action == .proposalRejected ? "Bring back this draft?" : "Undo this week’s change?"
    }

    func dialogMessage(_ entry: ChangeEntry) -> String {
        entry.action == .proposalRejected
            ? "The draft waits for you again, if it hasn’t expired."
            : "This week’s workout goes back to what the program says."
    }
}
