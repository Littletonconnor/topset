import Contracts
import DesignSystem
import Store
import SwiftUI

/// Friends on Today, in one card: a bar each for the lifter and the
/// last two to train, this week's trail, and one line. The pictures open
/// Friends; the line opens what it is about. Cheers on the lifter's own
/// workout come first, because that is what they came to find, then their
/// closest race, then whoever trained last with Cheer beside them.
struct FriendsCard: View {
    let home: FriendsHome
    let onOpen: (FriendWorkoutRecord) -> Void
    let onCheer: (FriendWorkoutRecord) -> Void

    @State private var cheers = 0
    /// The full bar's page, open.
    @State private var full: FullBar?
    /// The Monday of the last full bar the lifter opened.
    @AppStorage("friends.fullBar.seen") private var seenFull = ""

    private var week: FriendsWeek { home.week }

    var body: some View {
        VStack(spacing: 0) {
            NavigationLink(value: FriendsScreenRoute()) {
                VStack(spacing: 0) {
                    if week.showsBar { bars }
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
            if let full = home.full, full.id != seenFull {
                fullLine(full)
            } else if let cheered = home.cheers {
                cheersLine(cheered)
            } else if let race = home.race {
                ClosestRaceLine(race: race, today: home.today)
            } else if let latest = home.latest {
                newsLine(latest)
            }
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
        .cue(.lightTap, trigger: cheers)
        .fullScreenCover(item: $full) { FullBarScreen(full: $0) }
    }

    private var bars: some View {
        VStack(spacing: Space.s1) {
            HStack {
                Text("Friends this week").font(.topsetHeadline).foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            WeekBars(bars: week.bars)
        }
        .padding(.vertical, Space.s3)
    }

    private func fullLine(_ bar: FullBar) -> some View {
        Button {
            seenFull = bar.id
            full = bar
        } label: {
            HStack(spacing: Space.s3) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("You filled your bar").font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text("Every workout you planned this week is done").font(.topsetFootnote).foregroundStyle(
                        Palette.ink2)
                }
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .frame(minHeight: 60)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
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
                        Text(verbatim: home.landed ? FriendNews.withCheer(workout) : FriendNews.headline(workout))
                            .font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                            .maxLines(1)
                        Text(
                            verbatim: home.landed
                                ? "\(FriendNews.title(workout)), \(FriendsText.day(workout.localDate))"
                                : FriendsText.day(workout.localDate)
                        )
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
                FaceStack(people: cheered.faces, colors: week.colors)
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
    /// Only the hands, or the check, where a bar shares the row.
    var compact = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            let label = Label(
                workout.cheered ? "Cheered" : "Cheer", systemImage: workout.cheered ? "checkmark" : "hands.clap")
            if compact { label.labelStyle(.iconOnly) } else { label }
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

/// The race with least between the two of you, on Today: "You’re level", and what it is on.
private struct ClosestRaceLine: View {
    let race: Race
    let today: String

    var body: some View {
        NavigationLink(value: RaceRoute(raceID: race.id)) {
            HStack(spacing: Space.s3) {
                RaceFace(side: race.friend, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: RaceText.standing(race)).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    Text(
                        "\(RaceText.name(race.kind)) with \(race.friend.firstName) · \(RaceText.timing(race, today: today))"
                    )
                    .font(.topsetFootnote)
                    .foregroundStyle(Palette.ink2)
                }
                .maxLines(2)
                Spacer(minLength: Space.s2)
                Chevron()
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s2)
            .frame(minHeight: 60)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
