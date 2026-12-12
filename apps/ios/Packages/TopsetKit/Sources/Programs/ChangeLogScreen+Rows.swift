import DesignSystem
import Foundation
import Store
import SwiftUI

/// The change log's rows and words.
extension ChangeLogScreen {
    func waitingRow(_ proposal: Proposal) -> some View {
        HStack(spacing: Space.s3) {
            ReviewAvatar(.ai(proposal.authorName))
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: proposal.title).font(.topsetCallout.weight(.semibold)).foregroundStyle(Palette.ink)
                    .lineLimit(2)
                Text(
                    verbatim:
                        "\(proposal.authorName) · \(ProgramTimeline.when(proposal.createdAt, now: .now, calendar: .current))"
                )
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            if let onReview {
                Button("Review") { onReview(proposal.id) }
                    .buttonStyle(.pillProminent)
            }
        }
        .padding(Space.s4)
        .background(Palette.surface1, in: .rect(cornerRadius: Radius.xl))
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
