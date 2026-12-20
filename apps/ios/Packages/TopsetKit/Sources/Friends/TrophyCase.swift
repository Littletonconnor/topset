import Contracts
import DesignSystem
import SwiftUI

/// A trophy case: each kind won, with how many times. Drawn in ink like every
/// other mark, never gold. Friends see only the trophy and its count, never
/// who it was won against.
struct TrophyCase: View {
    let trophies: [TrophyCountRecord]
    var title: LocalizedStringKey = "Trophies"

    private let columns = [GridItem(.adaptive(minimum: 96), spacing: Space.s3)]

    var body: some View {
        if !trophies.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel(title)
                LazyVGrid(columns: columns, alignment: .leading, spacing: Space.s3) {
                    ForEach(ordered) { trophy in tile(trophy) }
                }
                .padding(Space.s4)
                .cardSurface()
            }
        }
    }

    /// In the order the kinds are listed, so the case reads the same for everyone.
    private var ordered: [TrophyCountRecord] {
        TrophyKind.allCases.compactMap { kind in trophies.first { $0.kind == kind } }
    }

    private func tile(_ trophy: TrophyCountRecord) -> some View {
        VStack(spacing: Space.s1) {
            Image(systemName: ChallengeText.trophySymbol(trophy.kind))
                .font(.title2)
                .foregroundStyle(Palette.ink)
                .frame(height: 32)
                .accessibilityHidden(true)
            Text(verbatim: ChallengeText.trophyName(trophy.kind))
                .font(.topsetFootnote)
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
            Text(verbatim: "×\(trophy.count)")
                .font(.topsetFootnote)
                .monospacedDigit()
                .foregroundStyle(Palette.ink2)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
