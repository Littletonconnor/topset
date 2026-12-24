import Contracts
import DesignSystem
import Store
import SwiftUI

/// A finished workout on Friends or a friend's page: the best lift in the
/// landscape with who and what over the sky, the lifts with their top sets when shared, and Cheer. The reader's own
/// workouts show who cheered them, with no Cheer button.
struct FriendWorkoutCard: View {
    let workout: FriendWorkoutRecord
    let meID: String?
    var color: PlateColor?
    /// Nil on the reader's own workout.
    let onCheer: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var typeSize

    private var mine: Bool { workout.athleteID == meID }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            top
            ForEach(workout.lifts, id: \.exerciseID) { lift in
                FriendLiftRow(lift: lift)
            }
            footer
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private var top: some View {
        if typeSize.isAccessibilitySize {
            header(ink: Palette.ink, quiet: Palette.ink2)
        } else {
            let ink = TrailLight(at: .now).ink
            FriendScene(workout: workout, across: 0.8)
                .frame(height: 136)
                .overlay(alignment: .topLeading) { header(ink: ink, quiet: ink).padding(.trailing, 116) }
                .padding(.bottom, Space.s2)
        }
    }

    private func header(ink: Color, quiet: Color) -> some View {
        HStack(spacing: Space.s3) {
            FriendFace(id: workout.athleteID, name: workout.displayName, me: mine, color: color)
            VStack(alignment: .leading, spacing: 2) {
                Text(
                    verbatim:
                        "\(mine ? "You" : FriendsText.firstName(workout.displayName)) · \(FriendNews.title(workout))"
                )
                .font(.topsetHeadline)
                .foregroundStyle(ink)
                .maxLines(2)
                Text(verbatim: FriendsText.meta(minutes: workout.minutes, localDate: workout.localDate))
                    .font(.topsetFootnote)
                    .foregroundStyle(quiet)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.s4)
        .padding(.top, Space.s3)
        .padding(.bottom, Space.s1)
        .accessibilityElement(children: .combine)
    }

    private var footer: some View {
        SideBySide {
            HStack(spacing: Space.s2) {
                if let line = FriendsText.cheered(workout.cheeredBy, meID: meID) {
                    FaceStack(people: workout.cheeredBy, meID: meID)
                    Text(verbatim: line)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .maxLines(1)
                }
            }
        } trailing: {
            // A cheer is for a workout: a walk or a run gets none.
            if let onCheer, !mine, workout.metres == nil { CheerButton(workout: workout, action: onCheer) }
        }
        .frame(minHeight: HitTarget.min)
        .padding(.horizontal, Space.s4)
        .padding(.top, Space.s1)
        .padding(.bottom, Space.s3)
    }
}

/// One lift in a friend's workout: its drawing, a star for a new best, and the top set when they share weights.
struct FriendLiftRow: View {
    let lift: FriendLiftRecord

    var body: some View {
        HStack(spacing: Space.s3) {
            ExerciseIcon(lift.exerciseID, size: 36)
            SideBySide {
                HStack(spacing: Space.s3) {
                    Text(verbatim: Catalog.name(lift.exerciseID))
                        .font(.topsetBody)
                        .foregroundStyle(Palette.ink)
                        .maxLines(2)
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
}
