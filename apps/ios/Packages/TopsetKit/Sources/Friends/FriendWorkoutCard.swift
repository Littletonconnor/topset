import Contracts
import DesignSystem
import Store
import SwiftUI

/// A finished workout on Friends or a friend's page: who, what, the
/// lifts with their top sets when shared, and Cheer. The reader's own
/// workouts show who cheered them, with no Cheer button.
struct FriendWorkoutCard: View {
    let workout: FriendWorkoutRecord
    let meID: String?
    /// Nil on the reader's own workout.
    let onCheer: (() -> Void)?

    private var mine: Bool { workout.athleteID == meID }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            ForEach(workout.lifts, id: \.exerciseID) { lift in
                liftRow(lift)
            }
            footer
        }
        .cardSurface()
        .accessibilityElement(children: .contain)
    }

    private var header: some View {
        HStack(spacing: Space.s3) {
            FriendFace(name: workout.displayName, me: mine)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "\(mine ? "You" : FriendsText.firstName(workout.displayName)) · \(workout.name)")
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                Text(verbatim: FriendsText.meta(minutes: workout.minutes, localDate: workout.localDate))
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .padding(.top, Space.s3)
        .padding(.bottom, Space.s1)
        .accessibilityElement(children: .combine)
    }

    private func liftRow(_ lift: FriendLiftRecord) -> some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 36)
            SideBySide {
                HStack(spacing: Space.s3) {
                    Text(verbatim: Catalog.name(lift.exerciseID))
                        .font(.topsetBody)
                        .foregroundStyle(Palette.ink)
                        .maxLines(1)
                    if lift.newBest { NewBestMark(.star) }
                }
            } trailing: {
                if let top = lift.topSet {
                    Text(verbatim: FriendsText.topSet(top))
                        .font(.topsetBody)
                        .monospacedDigit()
                        .foregroundStyle(Palette.ink2)
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s1)
        .accessibilityElement(children: .combine)
    }

    private var footer: some View {
        SideBySide {
            HStack(spacing: Space.s2) {
                if let line = FriendsText.cheered(workout.cheeredBy, meID: meID) {
                    FaceStack(names: workout.cheeredBy.map { ($0.displayName, $0.athleteID == meID) })
                    Text(verbatim: line)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .maxLines(1)
                }
            }
        } trailing: {
            if let onCheer, !mine {
                Button(action: onCheer) {
                    Label(
                        workout.cheered ? "Cheered" : "Cheer",
                        systemImage: workout.cheered ? "hands.clap.fill" : "hands.clap")
                }
                .buttonStyle(PillButtonStyle(prominent: !workout.cheered))
                .accessibilityHint(workout.cheered ? "Takes your cheer back" : "Tells them you saw it")
            }
        }
        .frame(minHeight: HitTarget.min)
        .padding(.horizontal, Space.s4)
        .padding(.top, Space.s1)
        .padding(.bottom, Space.s3)
    }
}
