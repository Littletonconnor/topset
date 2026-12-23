import Contracts
import DesignSystem
import SwiftUI

/// A trophy case: each kind won as a plate, with how many times. In plate
/// colours, never gold. Friends see only the trophy and its count, never
/// who it was won against; in your own case a trophy opens its story.
struct TrophyCase: View {
    let trophies: [TrophyCountRecord]
    var title: LocalizedStringKey = "Trophies"
    /// Opens a trophy's story; nil for a friend's case.
    var onOpen: ((TrophyCountRecord) -> Void)?

    /// Wider columns for larger text, so "champion" never breaks mid-word.
    @ScaledMetric(relativeTo: .footnote) private var columnWidth: CGFloat = 96

    var body: some View {
        if !trophies.isEmpty {
            VStack(alignment: .leading, spacing: Space.s3) {
                SectionLabel(title)
                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: min(columnWidth, 200)), spacing: Space.s3)],
                    alignment: .leading, spacing: Space.s3
                ) {
                    ForEach(ordered) { trophy in
                        if let onOpen {
                            Button {
                                onOpen(trophy)
                            } label: {
                                tile(trophy)
                            }
                            .buttonStyle(.plain)
                        } else {
                            tile(trophy)
                        }
                    }
                }
                .padding(Space.s4)
                .cardSurface()
            }
        }
    }

    /// Showing up first, then wins, so the case reads the same for everyone.
    private var ordered: [TrophyCountRecord] {
        ChallengeText.trophyOrder.compactMap { kind in trophies.first { $0.kind == kind } }
    }

    private func tile(_ trophy: TrophyCountRecord) -> some View {
        VStack(spacing: Space.s1) {
            TrophyPlate(
                ChallengeText.trophySymbol(trophy.kind), color: ChallengeText.trophyColor(trophy.kind), size: 68
            )
            .padding(.bottom, Space.s1)
            Text(verbatim: ChallengeText.trophyName(trophy.kind))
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
