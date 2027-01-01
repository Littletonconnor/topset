import Contracts
import DesignSystem
import SwiftUI

/// The challenges that ended in one month: its name, how many the lifter won, and a row for each.
struct PastRaceMonth: View {
    let month: PastRaces.Month
    let onOpen: (ChallengeResultRecord) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s3) {
            SideBySide(alignment: .firstTextBaseline) {
                Text(verbatim: month.name).font(.topsetTitle3).foregroundStyle(Palette.ink)
            } trailing: {
                if let tally = month.tally {
                    Text(verbatim: tally).font(.topsetCallout).monospacedDigit().foregroundStyle(Palette.ink2)
                }
            }
            .padding(.horizontal, Space.s1)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            PastRaceRows(rows: month.results) { result in
                Button {
                    onOpen(result)
                } label: {
                    PastRaceRow(
                        kind: Race.Kind(result.kind).flatMap(TrophyKind.init), title: ChallengeText.outcome(result),
                        isPlate: result.outcome != .won
                    ) {
                        PastRaceScores(scores: ChallengeText.scores(result))
                    }
                }
            }
        }
    }
}

/// Rows in one card, a line between each that starts under the words.
struct PastRaceRows<Item: Identifiable, Row: View>: View {
    let rows: [Item]
    @ViewBuilder let row: (Item) -> Row

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            ForEach(rows) { item in
                if item.id != rows.first?.id {
                    Divider().overlay(Palette.separator)
                        .padding(.leading, typeSize.isAccessibilitySize ? Space.s4 : PastRaceMark.inset)
                }
                row(item)
            }
        }
        .buttonStyle(.plain)
        .cardSurface()
    }
}

/// Where a row's cup or plate stands, and where its words start.
private enum PastRaceMark {
    static let width: CGFloat = 44
    static let inset: CGFloat = Space.s4 + width + Space.s3
}

/// One thing done: the cup the lifter won with it or the challenge's plate, its name, and a line under it.
struct PastRaceRow<Detail: View>: View {
    /// Nil for a challenge this build doesn't know the cup of.
    let kind: TrophyKind?
    let title: String
    /// Somebody else won it, or it gives no cup.
    let isPlate: Bool
    @ViewBuilder let detail: Detail

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Space.s3) {
            // At the largest text the words take the whole row, and say who won.
            if !typeSize.isAccessibilitySize { mark.frame(width: PastRaceMark.width) }
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.topsetHeadline).foregroundStyle(Palette.ink)
                detail.font(.topsetFootnote).monospacedDigit()
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: 76)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var mark: some View {
        if let kind {
            if isPlate {
                TrophyPlate(ChallengeText.trophySymbol(kind), color: ChallengeText.trophyColor(kind), size: 30)
            } else {
                TrophyPicture(kind: kind, width: 42)
            }
        }
    }
}

/// "You 12.4 mi   Jo 10.1 mi": whoever won in full ink, everyone else quieter. A line each at the largest text.
private struct PastRaceScores: View {
    let scores: [ChallengeText.Score]

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(scores, id: \.self) { text($0) }
            }
        } else {
            scores.dropFirst().reduce(scores.first.map(text) ?? Text(verbatim: "")) { line, score in
                Text("\(line)   \(text(score))")
            }
            .maxLines(3)
        }
    }

    /// Its own spaces never break, so a line ends between two people.
    private func text(_ score: ChallengeText.Score) -> Text {
        Text(verbatim: score.text.replacing(" ", with: "\u{A0}"))
            .foregroundStyle(score.isWinner ? Palette.ink : Palette.ink2)
    }
}
