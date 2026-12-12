import DesignSystem
import Foundation
import Store
import SwiftUI

/// The change log's rows and words.
extension ChangeLogScreen {
    /// Before any program: what will show up here, and the two ways to get one.
    var empty: some View {
        VStack(spacing: Space.s3) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Palette.ink2)
                .frame(width: 64, height: 64)
                .background(Palette.surface2, in: .rect(cornerRadius: Radius.md))
                .accessibilityHidden(true)
            Text("No versions yet")
                .font(.topsetTitle3).foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Text(
                "When you build a program, edit one, or accept a draft from your AI, it shows up here with who made it. You can undo any change."
            )
            .font(.topsetBody).foregroundStyle(Palette.ink2)
            .multilineTextAlignment(.center)
            if let onStart {
                VStack(spacing: Space.s2) {
                    PrimaryButton("Ask your AI for a program", systemImage: "sparkles") { onStart(.ask) }
                    SecondaryButton("Build one yourself") { onStart(.build) }
                }
                .padding(.top, Space.s4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Space.s5)
        .padding(.top, Space.s8 * 2)
    }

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
