import Contracts
import DesignSystem
import SwiftUI

/// Everyone by challenges won, the most first, with the plates from their cups; all at 0 until somebody wins. A row
/// opens their shelf.
struct LeaderTrophies: View {
    let ranked: [Leaders.Ranked]

    /// The three who have won the most, on blocks; before anyone has, the cup they are all after.
    struct Sky: View {
        let ranked: [Leaders.Ranked]
        let light: TrailLight

        var body: some View {
            RankHeadline(
                title: LeaderText.trophiesTitle, line: LeaderText.trophiesLine(LeaderGap(ranked)), light: light)
            LeaderPodium(ranked: ranked, size: .page, light: light, isOverList: true).padding(.bottom, Self.under)
        }

        /// Between the blocks and the end of the picture.
        private static let under = Space.s6

        static func stage(_ ranked: [Leaders.Ranked]) -> Landscape.Stage {
            LeaderGap(ranked) == .open
                ? .firstTrophy(.page, foot: 72, under: under, hasFaces: false) : .podium(.page, foot: 72, under: under)
        }
    }

    var body: some View {
        // Only the rows on screen, since a lifter can have a hundred friends.
        LazyVStack(spacing: 0) {
            ForEach(ranked) { entry in
                if entry.id != ranked.first?.id { Divider().padding(.leading, LeaderRowInset.divider) }
                NavigationLink(value: TrophyShelfRoute(personID: entry.id)) { row(entry) }.buttonStyle(.plain)
            }
        }
        .cardSurface()
        .clipShape(.rect(cornerRadius: Radius.xl))
    }

    private func row(_ entry: Leaders.Ranked) -> some View {
        LeaderRow(place: entry.hasNone ? nil : entry.place, person: entry.person, detail: nil) {
            HStack(spacing: Space.s2) {
                TrophyPlates(trophies: entry.person.trophies)
                Text(verbatim: "\(entry.count)").font(.topsetTitle3).monospacedDigit()
                    .foregroundStyle(entry.hasNone ? Palette.ink2 : Palette.ink)
                    .fixedSize()
                    .frame(minWidth: 26, alignment: .trailing)
                Chevron()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: entry.hasNone ? entry.person.name : "\(entry.place), \(entry.person.name)"))
        .accessibilityValue(Text(verbatim: LeaderText.trophies(entry.count)))
    }
}

/// Where the line between two rows starts: under the name.
enum LeaderRowInset {
    static let divider: CGFloat = 66
}

/// Someone in a ranking: the face, the name and what they have. The order says the place, so only VoiceOver reads it.
struct LeaderRow<Trailing: View>: View {
    /// Nil for someone with nothing to rank.
    let place: Int?
    let person: Leaders.Person
    let detail: String?
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(spacing: Space.s3) {
            LeaderFace(person: person)
            SideBySide {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: person.name).font(.topsetHeadline).foregroundStyle(Palette.ink)
                        .accessibilityLabel(Text(verbatim: place.map { "\($0), \(person.name)" } ?? person.name))
                    if let detail {
                        DottedText(verbatim: detail).font(.topsetFootnote).monospacedDigit().foregroundStyle(
                            Palette.ink2)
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
        .contentShape(.rect)
    }
}

/// The plates off someone's cups, one over the next.
struct TrophyPlates: View {
    /// As many as fit beside a name, and fewer once the count is wide too.
    private static let most = 9
    private static let mostOfMany = 4
    let kinds: [TrophyKind]

    init(trophies: [TrophyCountRecord]) {
        let all = trophies.flatMap { Array(repeating: $0.kind, count: $0.count) }
        kinds = Array(all.prefix(all.count > Self.most ? Self.mostOfMany : Self.most))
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

/// The three who lead, first in the middle; with one friend, the two of them. Before anyone has won, the first trophy.
struct LeaderPodium: View {
    let ranked: [Leaders.Ranked]
    let size: PodiumSize
    let light: TrailLight
    /// The list under it has everyone and their count, so the blocks say who and the first trophy stands alone.
    var isOverList = false

    var body: some View {
        if LeaderGap(ranked) == .open {
            FirstTrophy(isOverList ? [] : Self.everyone(ranked), size: size, light: light) { face($0, $1) }
        } else {
            Podium(Self.blocks(ranked, named: isOverList), size: size, light: light) { face($0, $1) }
        }
    }

    private func face(_ id: String, _ size: CGFloat) -> some View {
        LeaderFace(person: ranked.first { $0.id == id }?.person, size: size)
    }

    /// Everyone who could win the first, the lifter first.
    static func everyone(_ ranked: [Leaders.Ranked]) -> [String] {
        ranked.sorted { $0.person.me && !$1.person.me }.map(\.id)
    }

    static func blocks(_ ranked: [Leaders.Ranked], named: Bool = false) -> [PodiumBlock] {
        let top = Array(ranked.prefix(3))
        // Second, first, third, as a podium stands.
        let order = top.count == 3 ? [top[1], top[0], top[2]] : top
        return order.map { entry in
            PodiumBlock(
                id: entry.id, mark: entry.hasNone ? nil : entry.person.trophies.first?.kind.mark,
                label: named ? entry.person.name : entry.hasNone ? "" : "\(entry.count)",
                place: entry.hasNone ? 3 : entry.place)
        }
    }
}
