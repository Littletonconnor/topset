import Contracts
import DesignSystem
import Store
import SwiftData
import SwiftUI

/// The running challenges a finished workout moved, on Workout complete: the
/// sets just done pull the lifter's rope or let them throw the ball, and older kinds have a line
/// each. Read from the phone's copy with no network call. It takes no space
/// for a lifter with no challenge that counts workouts.
public struct CountsForCard: View {
    @Query private var states: [FriendsState]
    private let today: String
    private let sync: SyncService

    /// - Parameters:
    ///   - localDate: the finished workout's day, "2026-12-18".
    ///   - sync: throws a ball the workout has earned.
    public init(localDate: String, sync: SyncService) {
        today = localDate
        self.sync = sync
    }

    public var body: some View {
        if let state = states.first {
            let challenges = state.challenges
            let pulls = challenges.running.contains {
                $0.kind == .week && $0.startsOn <= today && today <= $0.endsOn
            }
            let rows = CountsForText.rows(challenges, today: today)
            let canThrow = challenges.running.contains { $0.ball?.canThrow == true && $0.endsOn >= today }
            if pulls || canThrow || !rows.isEmpty {
                VStack(alignment: .leading, spacing: Space.s4) {
                    if canThrow { BallAfterWorkout(state: state, sync: sync) }
                    if pulls { TugAfterWorkout(state: state, today: today) }
                    if !rows.isEmpty { CountsForRows(rows: rows, challenges: challenges) }
                }
            }
        }
    }
}

/// The older kinds, a line each.
private struct CountsForRows: View {
    let rows: [CountsForText.Row]
    let challenges: ChallengesRecord

    /// Whoever it is against, first in a group.
    private func friend(in row: CountsForText.Row) -> ChallengeMemberRecord? {
        challenges.running.first { $0.id == row.id }?.members.first { !$0.me }
    }

    var body: some View {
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
