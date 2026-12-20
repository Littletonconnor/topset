import Contracts
import DesignSystem
import Store
import SwiftUI

/// What the start sheet opens with: a friend already picked (from their page
/// or the first-friend card), a kind already picked, or a rematch.
struct ChallengeStart: Identifiable {
    var friend: FriendRecord?
    var kind: ChallengeKind?
    var lifts: [String] = []
    var rematch: ChallengeSpecRecord?
    var id: String { "\(friend?.athleteID ?? "-"):\(kind?.rawValue ?? "-"):\(rematch?.id ?? "-")" }
}

/// Start a challenge: every kind says how you win and how long it runs, in
/// one line; picking one shows its details, its three steps and who joins,
/// before anything is sent. Opens from Start on the tab and Challenge on a
/// friend's page.
struct ChallengeStartSheet: View {
    let start: ChallengeStart
    let tab: FriendsTabRecord
    let sync: SyncService

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            if let kind = start.kind {
                details(kind, isRoot: true)
            } else {
                kinds
                    .navigationDestination(for: ChallengeKind.self) { details($0, isRoot: false) }
            }
        }
    }

    private func details(_ kind: ChallengeKind, isRoot: Bool) -> some View {
        ChallengeSheet(
            kind: kind, friend: start.friend, tab: tab, lifts: start.lifts, sync: sync, rematch: start.rematch,
            isRoot: isRoot)
    }

    private var kinds: some View {
        List {
            Section("Lifting") { ForEach(ChallengeGuide.lifting, id: \.self, content: kindRow) }
            Section("Running") { ForEach(ChallengeGuide.running, id: \.self, content: kindRow) }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.bg)
        .navigationTitle(
            start.friend.map { "Challenge \(FriendsText.firstName($0.displayName))" } ?? "Start a challenge"
        )
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close", systemImage: "xmark") { dismiss() }
            }
        }
    }

    private func kindRow(_ kind: ChallengeKind) -> some View {
        NavigationLink(value: kind) {
            HStack(alignment: .top, spacing: Space.s3) {
                ChallengeGlyph(kind: kind)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Space.s2) {
                        Text(verbatim: ChallengeText.kindName(kind)).font(.topsetBody).foregroundStyle(Palette.ink)
                        Text(verbatim: ChallengeGuide.length(kind))
                            .font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2)
                            .padding(.horizontal, Space.s2)
                            .padding(.vertical, 2)
                            .background(Palette.fillControl, in: .capsule)
                    }
                    Text(verbatim: ChallengeGuide.line(kind)).font(.topsetFootnote).foregroundStyle(Palette.ink2)
                }
            }
            .padding(.vertical, Space.s1)
            .accessibilityElement(children: .combine)
        }
    }
}
