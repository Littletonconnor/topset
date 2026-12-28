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

/// The same on Today, one line tall and gold: the cup the lifter has won most, in front of the plate. Before they have
/// one it is whoever leads'; before anyone does, someone doing the lift the page opens on, or the first cup there is to win.
struct LeaderboardStrip: View {
    let leaders: Leaders

    var body: some View {
        NavigationLink(value: LeaderboardRoute()) {
            GoldCard("Leaderboard", detail: LeaderCardWords.standing(leaders), picture: picture)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private var picture: GoldCard.Picture {
        if let record = leaders.openingRecord { return .lift(record.picture) }
        let trophy = leaders.me?.trophies.first ?? leaders.trophies.first?.person.trophies.first
        return .cup(trophy?.kind.mark ?? .open)
    }
}

/// "Leaderboard" over how the lifter stands on what it opens on.
private struct LeaderCardWords: View {
    let leaders: Leaders
    let light: TrailLight

    static func standing(_ leaders: Leaders) -> String {
        leaders.opensOnRecords
            ? RecordText.headline(leaders.records)
            : LeaderGap(leaders.trophies).map { LeaderText.trophies($0) } ?? ""
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Leaderboard").font(.topsetTitle3)
            Text(verbatim: Self.standing(leaders))
                .font(.topsetCallout)
        }
        .onSky(light)
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
