import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// "Counts for" on Workout complete: the running challenges this workout
/// moved, read from the phone's copy with no network call. It takes no space
/// for a lifter with no running challenge that counts days.
public struct CountsForCard: View {
    @Query private var states: [FriendsState]
    private let today: String

    /// - Parameter localDate: the finished workout's day, "2026-12-18".
    public init(localDate: String) {
        today = localDate
    }

    public var body: some View {
        if let state = states.first {
            CountsForRows(challenges: state.challenges, today: today)
                .id(state.version)
        }
    }
}

/// The section itself, its rows worked out once when the stored challenges change.
private struct CountsForRows: View {
    let rows: [CountsForText.Row]
    private let challenges: ChallengesRecord

    init(challenges: ChallengesRecord, today: String) {
        rows = CountsForText.rows(challenges, today: today)
        self.challenges = challenges
    }

    /// Whoever it is against, first in a group.
    private func friend(in row: CountsForText.Row) -> ChallengeMemberRecord? {
        challenges.running.first { $0.id == row.id }?.members.first { !$0.me }
    }

    var body: some View {
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: Space.s2) {
                SectionLabel("Counts for").padding(.horizontal, Space.s1)
                Card {
                    VStack(spacing: Space.s3) {
                        ForEach(rows) { row in
                            if row.id != rows.first?.id { Divider() }
                            HStack(spacing: Space.s3) {
                                if let friend = friend(in: row) {
                                    FriendFace(id: friend.athleteID, name: friend.displayName)
                                }
                                VStack(alignment: .leading, spacing: Space.s1) {
                                    Text(verbatim: row.title)
                                        .font(.topsetBody.weight(.semibold))
                                        .foregroundStyle(Palette.ink)
                                    Text(verbatim: row.detail)
                                        .font(.topsetFootnote)
                                        .monospacedDigit()
                                        .foregroundStyle(Palette.ink2)
                                }
                                Spacer(minLength: 0)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
        }
    }
}
