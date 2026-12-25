import DesignSystem
import SwiftUI

/// Everyone in Match me with the letters of LIFT they have taken.
struct LetterRows: View {
    let sides: [Race.Side]

    private static let word = Array("LIFT").map(String.init)
    @ScaledMetric(relativeTo: .body) private var tile: CGFloat = 32

    var body: some View {
        VStack(spacing: Space.s2) {
            ForEach(sides) { side in
                HStack(spacing: Space.s3) {
                    RaceFace(side: side, size: 32)
                    SideBySide {
                        Text(verbatim: side.me ? String(localized: "You") : side.firstName)
                            .font(.topsetHeadline)
                            .foregroundStyle(Palette.ink)
                            .maxLines(1)
                    } trailing: {
                        HStack(spacing: Space.s1) {
                            ForEach(Self.word.indices, id: \.self) { index in letter(index, taken: side.play.letters) }
                        }
                    }
                }
                .frame(minHeight: 40)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: spoken(side)))
            }
        }
    }

    private func letter(_ index: Int, taken: Int) -> some View {
        let isTaken = index < taken
        return Text(verbatim: Self.word[index])
            .font(.topsetHeadline)
            .foregroundStyle(isTaken ? Color.white : Palette.ink3)
            .frame(width: tile, height: tile)
            .background(isTaken ? Palette.plateRed : Palette.fillControl, in: .rect(cornerRadius: Radius.sm))
    }

    private func spoken(_ side: Race.Side) -> String {
        let who = side.me ? String(localized: "You") : side.firstName
        return "\(who), \(GameText.figure(side, kind: .match))"
    }
}
