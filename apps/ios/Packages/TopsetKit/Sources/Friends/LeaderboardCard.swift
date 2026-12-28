import Contracts
import DesignSystem
import SwiftUI

/// The way into the leaderboard, at the top of Friends: who leads on the podium, and how far off the lifter is. Until
/// somebody has a trophy it is the record the page opens on.
struct LeaderboardCard: View {
    let leaders: Leaders

    var body: some View {
        let light = TrailLight(at: .now)
        NavigationLink(value: LeaderboardRoute()) {
            Group {
                if let record = leaders.openingRecord { held(record, light) } else { podium(light) }
            }
            .clipShape(.rect(cornerRadius: Radius.xl))
            .contentShape(.rect(cornerRadius: Radius.xl))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private func top(_ light: TrailLight) -> some View {
        HStack(alignment: .top, spacing: Space.s3) {
            LeaderCardWords(leaders: leaders, light: light)
            Chevron(on: light).padding(.top, Space.s1)
        }
    }

    private func podium(_ light: TrailLight) -> some View {
        VStack(spacing: 0) {
            top(light).padding([.horizontal, .top], Space.s4)
            // The room over it keeps the plate clear of the words.
            LeaderPodium(ranked: leaders.trophies, size: .card, light: light).padding(.vertical, Space.s4)
        }
        .background {
            Landscape(
                light: light,
                stage: LeaderGap(leaders.trophies) == .open
                    ? .firstTrophy(.card, foot: 48, under: Space.s4)
                    : .podium(.card, foot: 48, under: Space.s4))
        }
    }

    /// Whoever holds it, beside someone doing the lift.
    private func held(_ record: RecordBoard, _ light: TrailLight) -> some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            top(light)
            Spacer(minLength: 0)
            LeaderFace(person: record.holder.person, size: 36).overlay { Circle().stroke(.white, lineWidth: 2) }
        }
        .padding(Space.s4)
        .frame(maxWidth: .infinity, minHeight: 190, alignment: .topLeading)
        .background { LiftScene(record.picture, light: light, across: 0.74, share: 0.62) }
    }
}

/// The same on Today, one line tall: the cup the lifter has won most stands on the ground in front of the plate.
/// Before they have one it is whoever leads'; before anyone does, someone doing the lift the page opens on, or the first
/// cup there is to win.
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
                Chevron(on: light)
            }
            .padding(.horizontal, Space.s4)
            .padding(.vertical, Space.s3)
            .frame(minHeight: 104)
            .background {
                if let record = leaders.openingRecord {
                    LiftScene(record.picture, light: light, across: 0.75)
                } else {
                    trophy(light)
                }
            }
            .clipShape(.rect(cornerRadius: Radius.xl))
            .contentShape(.rect(cornerRadius: Radius.xl))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private func trophy(_ light: TrailLight) -> some View {
        Landscape(
            light: light,
            stage: .init(
                foot: 16, up: Self.under + Self.cup * TrophyCup.tall * 0.56, trailing: Self.middle, radius: 44)
        )
        .overlay(alignment: .bottomTrailing) {
            TrophyCup(
                (leaders.me?.trophies.first ?? leaders.trophies.first?.person.trophies.first)?.kind.mark ?? .open
            )
            .frame(width: Self.cup, height: Self.cup * TrophyCup.tall)
            .padding(.trailing, Self.middle - Self.cup / 2)
            .padding(.bottom, Self.under)
        }
    }
}

/// "Leaderboard" over how the lifter stands on what it opens on.
private struct LeaderCardWords: View {
    let leaders: Leaders
    let light: TrailLight

    private var standing: String {
        leaders.opensOnRecords
            ? RecordText.headline(leaders.records)
            : LeaderGap(leaders.trophies).map { LeaderText.trophies($0) } ?? ""
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Leaderboard").font(.topsetTitle3)
            Text(verbatim: standing)
                .font(.topsetCallout)
        }
        .foregroundStyle(light.ink)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
