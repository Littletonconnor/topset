import Contracts
import DesignSystem
import SwiftUI

/// A trophy case: a cup for each kind of challenge won and a plate for what is given along the way,
/// with how many times. In steel and plate colours, never gold. Friends see only the trophy and its count, never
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

/// A cup for a challenge won, or the plate for a trophy given along the way.
struct TrophyPicture: View {
    let kind: TrophyKind
    let width: CGFloat

    var body: some View {
        if kind.isCup {
            TrophyCup(kind.mark).frame(width: width, height: width * TrophyCup.tall)
        } else {
            TrophyPlate(ChallengeText.trophySymbol(kind), color: ChallengeText.trophyColor(kind), size: width)
        }
    }
}
