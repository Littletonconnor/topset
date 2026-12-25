import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// Bingo's page: the lifter's own card with every square named, then everyone
/// else's in small, and the button for what is closest to a row.
struct BingoPage: View {
    let race: Race
    let start: RaceStarts
    let play: MakePlay

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.s4) {
                RaceTitle(race: race, alignment: typeSize.isAccessibilitySize ? .leading : .center)
                    .foregroundStyle(Palette.ink)
                    .frame(maxWidth: .infinity, alignment: typeSize.isAccessibilitySize ? .leading : .center)
                BingoGrid(card: race.game.card, play: race.me.play)
                Card { others }
                Card { GamePanel(race: race, catcher: .constant(nil), play: play, start: start) }
            }
            .padding(.horizontal, Space.s4)
            .padding(.bottom, Space.s6)
        }
    }

    private var others: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 160 : 96), spacing: Space.s3)],
            spacing: Space.s4
        ) {
            ForEach(race.others + race.waiting) { side in
                VStack(spacing: Space.s2) {
                    HStack(spacing: Space.s2) {
                        RaceFace(side: side, size: 32)
                        SmallBingo(play: side.play)
                    }
                    Text(verbatim: side.firstName)
                        .font(.topsetFootnote)
                        .foregroundStyle(Palette.ink2)
                        .maxLines(1)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: "\(side.firstName), \(Self.standing(side))"))
            }
        }
    }

    private static func standing(_ side: Race.Side) -> String {
        side.isIn ? GameText.figure(side, kind: .bingo) : String(localized: "Hasn’t answered")
    }
}

/// The card: nine squares, the ticked ones filled and a finished row in gold.
struct BingoGrid: View {
    let card: [BingoSquare]
    let play: RacePlay

    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .footnote) private var tall: CGFloat = 118

    var body: some View {
        // Words this large need a line each, and the squares keep their order.
        let count = typeSize.isAccessibilitySize ? 1 : 3
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.s2), count: count), spacing: Space.s2)
        {
            ForEach(Array(card.enumerated()), id: \.offset) { index, square in
                BingoTile(
                    square: square, isTicked: play.squares.contains(index), isInRow: play.line.contains(index),
                    height: typeSize.isAccessibilitySize ? nil : tall)
            }
        }
        .cue(.selection, trigger: play.squares)
    }
}

/// One square: what ticks it, with its drawing until it is.
private struct BingoTile: View {
    let square: BingoSquare
    let isTicked: Bool
    let isInRow: Bool
    let height: CGFloat?

    var body: some View {
        VStack(spacing: Space.s2) {
            if isTicked {
                Image(systemName: "checkmark.circle.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 40, height: 40)
            } else {
                ExerciseIcon(square.exerciseID, size: 40)
            }
            Text(verbatim: square.title)
                .font(isTicked ? .topsetFootnote.weight(.semibold) : .topsetFootnote)
                .multilineTextAlignment(.center)
                .maxLines(3)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(isInRow ? Color.black : isTicked ? Palette.onAccent : Palette.ink)
        .padding(Space.s2)
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
        .background(
            isInRow ? Palette.plateYellow : isTicked ? Palette.accent : Palette.surface1,
            in: .rect(cornerRadius: Radius.xl)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: square.title))
        .accessibilityValue(isTicked ? Text("Ticked") : Text("Not yet"))
    }
}

/// Someone else's card, just its squares.
private struct SmallBingo: View {
    let play: RacePlay

    var body: some View {
        VStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { column in
                        let index = row * 3 + column
                        RoundedRectangle(cornerRadius: 3)
                            .fill(color(index))
                            .frame(width: 11, height: 11)
                    }
                }
            }
        }
    }

    private func color(_ index: Int) -> Color {
        if play.line.contains(index) { return Palette.plateYellow }
        return play.squares.contains(index) ? Palette.accent : Palette.fillControlStrong
    }
}
