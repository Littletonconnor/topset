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
            .background { Landscape(light: light, stage: .init(foot: 48, sun: .init(x: 0.5, y: 0.72))) }
            .clipShape(.rect(cornerRadius: Radius.xl))
            .contentShape(.rect(cornerRadius: Radius.xl))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

/// The same on Today, one line tall, with the cup the lifter has won most.
struct LeaderboardStrip: View {
    let leaders: Leaders

    var body: some View {
        let light = TrailLight(at: .now)
        NavigationLink(value: LeaderboardRoute()) {
            HStack(spacing: Space.s3) {
                LeaderCardWords(leaders: leaders, light: light)
                TrophyCup((leaders.me?.trophies.first ?? leaders.trophies.first?.person.trophies.first)?.kind.mark)
                    .frame(width: 56, height: 70)
                    .padding(.trailing, Space.s2)
                Image(systemName: "chevron.right").font(.topsetHeadline).inFixedShape().foregroundStyle(light.ink)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .frame(minHeight: 96)
            .background { Landscape(light: light, stage: .init(foot: 14, sun: .init(x: 0.76, y: 0.6), radius: 0.11)) }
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
            Text(verbatim: LeaderGap(leaders.trophies).map { LeaderText.trophiesInFull($0) } ?? "")
                .font(.topsetCallout)
        }
        .foregroundStyle(light.ink)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
