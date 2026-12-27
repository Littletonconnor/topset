import Contracts
import DesignSystem
import SwiftUI

/// Everyone by challenges won, the most first, with the plates from their cups. A row opens their shelf.
struct LeaderTrophies: View {
    let ranked: [Leaders.Ranked]

    /// The three who have won the most, on blocks.
    struct Sky: View {
        let ranked: [Leaders.Ranked]
        let light: TrailLight

        var body: some View {
            LeaderHeadline(
                title: LeaderGap(ranked).map { LeaderText.trophies($0) } ?? "",
                detail: String(localized: "One for every challenge you win"), light: light)
            LeaderPodium(ranked: ranked, size: .page, light: light).padding(.bottom, Space.s6)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(ranked) { entry in
                if entry.id != ranked.first?.id { Divider().padding(.leading, 88) }
                NavigationLink(value: TrophyShelfRoute(personID: entry.id)) { row(entry) }.buttonStyle(.plain)
            }
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private func row(_ entry: Leaders.Ranked) -> some View {
        LeaderRow(place: entry.place, person: entry.person, detail: nil) {
            HStack(spacing: Space.s2) {
                TrophyPlates(trophies: entry.person.trophies)
                Text(verbatim: "\(entry.count)").font(.topsetTitle3).monospacedDigit().foregroundStyle(Palette.ink)
                    .frame(minWidth: 26, alignment: .trailing)
                Chevron()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(entry.place), \(entry.person.name)"))
        .accessibilityValue(Text(verbatim: LeaderText.trophies(entry.count)))
    }
}

/// A place in a ranking: the number, the face, the name and what they have. The lifter's own is tinted.
struct LeaderRow<Trailing: View>: View {
    /// Nil for someone who keeps the figure private.
    let place: Int?
    let person: Leaders.Person
    let detail: String?
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(spacing: Space.s3) {
            Text(verbatim: place.map { "\($0)" } ?? "").font(.topsetHeadline).monospacedDigit()
                .foregroundStyle(person.me ? Palette.ink : Palette.ink2)
                .frame(minWidth: 18)
            LeaderFace(person: person)
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: person.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    if let detail {
                        Text(verbatim: detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                    }
                }
                .maxLines(1)
            } trailing: {
                trailing()
            }
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s2)
        .frame(minHeight: 60)
        .background(person.me ? Palette.accentTint : .clear)
        .contentShape(.rect)
    }
}

/// The plates off someone's cups, one over the next.
struct TrophyPlates: View {
    /// As many as fit beside a name.
    private static let most = 9
    private let kinds: [TrophyKind]

    init(trophies: [TrophyCountRecord]) {
        kinds = Array(trophies.flatMap { Array(repeating: $0.kind, count: $0.count) }.prefix(Self.most))
    }

    var body: some View {
        HStack(spacing: -6) {
            ForEach(Array(kinds.enumerated()), id: \.offset) { _, kind in
                TrophyPlate(ChallengeText.trophySymbol(kind), color: ChallengeText.trophyColor(kind), size: 20)
                    .overlay { Circle().stroke(Palette.surface1, lineWidth: 1.5) }
            }
        }
    }
}

/// The three who lead, first in the middle; with one friend, the two of them.
struct LeaderPodium: View {
    let ranked: [Leaders.Ranked]
    let size: PodiumSize
    let light: TrailLight

    var body: some View {
        Podium(Self.blocks(ranked), size: size, light: light) { id, size in
            LeaderFace(person: ranked.first { $0.id == id }?.person, size: size)
        }
    }

    static func blocks(_ ranked: [Leaders.Ranked]) -> [PodiumBlock] {
        let top = Array(ranked.prefix(3))
        // Second, first, third, as a podium stands.
        let order = top.count == 3 ? [top[1], top[0], top[2]] : top
        let nobodyHas = top.allSatisfy(\.hasNone)
        return order.map { entry in
            PodiumBlock(
                id: entry.id, mark: entry.hasNone ? nil : entry.person.trophies.first?.kind.mark,
                count: entry.count, place: nobodyHas ? 2 : entry.place)
        }
    }
}
