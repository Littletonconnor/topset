import Contracts
import DesignSystem
import Store
import SwiftUI

/// Friends on Today, in one card: this week's bar, this week's trail, and one
/// line about a person. The pictures open Friends; the line opens the workout
/// it is about, with Cheer beside it. Cheers on the lifter's own workout come
/// before a friend's news, because that is what the lifter came to find.
struct FriendsCard: View {
    let home: FriendsHome
    let onOpen: (FriendWorkoutRecord) -> Void
    let onCheer: (FriendWorkoutRecord) -> Void

    @State private var cheers = 0

    private var week: FriendsWeek { home.week }

    var body: some View {
        VStack(spacing: 0) {
            NavigationLink(value: FriendsScreenRoute()) {
                VStack(spacing: 0) {
                    if week.showsBar { WeekBar(week: week).frame(height: 146) }
                    if week.showsTrail {
                        WeekTrail(week: week, people: home.tab.people, faceSize: 28).frame(height: 112)
                    }
                    if !week.showsBar, !week.showsTrail { plain }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: "\(String(localized: "Friends")). \(week.spoken)"))
            .accessibilityAddTraits(.isButton)
            if let cheered = home.cheers {
                cheersLine(cheered)
            } else if let latest = home.latest {
                newsLine(latest)
            }
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .cue(.lightTap, trigger: cheers)
    }

    /// Before the week's pictures have arrived: the way in, and nothing else.
    private var plain: some View {
        HStack {
            Text("Friends").font(.topsetHeadline).foregroundStyle(Palette.ink)
            Spacer()
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .frame(minHeight: 56)
    }

    private func newsLine(_ workout: FriendWorkoutRecord) -> some View {
        HStack(spacing: Space.s3) {
            FriendFace(
                id: workout.athleteID, name: workout.displayName, size: 36, color: week.colors[workout.athleteID])
            SideBySide {
                Button {
                    onOpen(workout)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: FriendNews.headline(workout))
                            .font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                            .maxLines(1)
                        Text(verbatim: FriendsText.day(workout.localDate))
                            .font(.topsetFootnote)
                            .foregroundStyle(Palette.ink2)
                    }
                    .frame(maxWidth: .infinity, minHeight: HitTarget.min, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            } trailing: {
                CheerButton(workout: workout) {
                    if !workout.cheered { cheers += 1 }
                    onCheer(workout)
                }
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
    }

    private func cheersLine(_ cheered: CheersText) -> some View {
        NavigationLink(value: FriendsScreenRoute()) {
            HStack(spacing: Space.s3) {
                FaceStack(people: cheered.faces)
                Text(verbatim: cheered.line)
                    .font(.topsetHeadline)
                    .foregroundStyle(Palette.ink)
                    .maxLines(2)
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .frame(minHeight: 60)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

/// Cheer on a friend's workout, or that you did. Tapping again takes it back.
struct CheerButton: View {
    let workout: FriendWorkoutRecord
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(
                workout.cheered ? "Cheered" : "Cheer", systemImage: workout.cheered ? "checkmark" : "hands.clap")
        }
        .buttonStyle(PillButtonStyle(prominent: !workout.cheered))
        .accessibilityLabel(
            workout.cheered
                ? Text("Cheered \(FriendsText.firstName(workout.displayName))")
                : Text("Cheer \(FriendsText.firstName(workout.displayName))")
        )
        .accessibilityHint(workout.cheered ? "Takes your cheer back" : "Tells them you saw it")
    }
}
