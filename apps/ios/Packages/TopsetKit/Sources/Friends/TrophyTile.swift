import Contracts
import DesignSystem
import SwiftUI

/// One kind of trophy: its picture, what it was won at and how many times.
struct TrophyTile: View {
    let trophy: TrophyCountRecord

    var body: some View {
        VStack(spacing: Space.s1) {
            TrophyPicture(kind: trophy.kind, width: 68)
                .frame(height: 68 * TrophyCup.tall, alignment: .bottom)
                .padding(.bottom, Space.s1)
            Text(verbatim: trophy.kind.shortName)
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .maxLines(2)
            Text(verbatim: "×\(trophy.count)")
                .font(.topsetFootnote)
                .monospacedDigit()
                .foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
