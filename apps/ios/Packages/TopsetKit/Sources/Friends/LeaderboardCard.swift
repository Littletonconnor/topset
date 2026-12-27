import Contracts
import DesignSystem
import SwiftUI

/// The way into the leaderboard, at the top of Friends: who leads on the podium, and how far off the lifter is.
struct LeaderboardCard: View {
    let leaders: Leaders

    var body: some View {
        let light = TrailLight(at: .now)
        NavigationLink(value: LeaderboardRoute()) {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: Space.s3) {
                    LeaderCardWords(leaders: leaders, light: light)
                    Image(systemName: "chevron.right")
                        .font(.topsetHeadline)
                        .inFixedShape()
                        .foregroundStyle(Palette.accent)
                        .frame(width: 36, height: 36)
                        .background(.white, in: .circle)
                        .accessibilityHidden(true)
                }
                .padding([.horizontal, .top], Space.s4)
                LeaderPodium(ranked: leaders.trophies, size: .card, light: light).padding(.bottom, Space.s4)
            }
            .background {
                Landscape(
                    light: light,
                    stage: LeaderGap(leaders.trophies) == .open
                        ? .firstTrophy(.card, foot: 48, under: Space.s4)
                        : .init(foot: 48, sun: .init(x: 0.5, y: 0.72)))
            }
            .clipShape(.rect(cornerRadius: Radius.xl))
            .contentShape(.rect(cornerRadius: Radius.xl))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

/// The same on Today, one line tall: the cup the lifter has won most stands on the ground in front of the plate.
/// Before they have one it is whoever leads', and before anyone does the first there is to win.
struct LeaderboardStrip: View {
    let leaders: Leaders

    private static let cup: CGFloat = 64
    /// From the trailing edge to the middle of the cup, and from the bottom to its foot.
    private static let middle: CGFloat = 92
    private static let under: CGFloat = 7

    var body: some View {
        let light = TrailLight(at: .now)
        NavigationLink(value: LeaderboardRoute()) {
            HStack(spacing: Space.s3) {
                LeaderCardWords(leaders: leaders, light: light)
                Color.clear.frame(width: Self.middle + Self.cup / 2 - Space.s4 - Space.s6, height: 1)
                Image(systemName: "chevron.right").font(.topsetHeadline).inFixedShape().foregroundStyle(light.ink)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .frame(minHeight: 104)
            .overlay(alignment: .bottomTrailing) {
                TrophyCup(
                    (leaders.me?.trophies.first ?? leaders.trophies.first?.person.trophies.first)?.kind.mark ?? .open
                )
                .frame(width: Self.cup, height: Self.cup * TrophyCup.tall)
                .padding(.trailing, Self.middle - Self.cup / 2)
                .padding(.bottom, Self.under)
            }
            .background {
                Landscape(
                    light: light,
                    stage: .init(
                        foot: 16, up: Self.under + Self.cup * TrophyCup.tall * 0.56, trailing: Self.middle, radius: 44))
            }
            .clipShape(.rect(cornerRadius: Radius.xl))
            .contentShape(.rect(cornerRadius: Radius.xl))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

/// "Leaderboard" over how the lifter stands on trophies.
private struct LeaderCardWords: View {
    let leaders: Leaders
    let light: TrailLight

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Leaderboard").font(.topsetTitle3)
            Text(verbatim: LeaderGap(leaders.trophies).map { LeaderText.trophies($0) } ?? "")
                .font(.topsetCallout)
        }
        .foregroundStyle(light.ink)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
