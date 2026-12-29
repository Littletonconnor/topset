import Contracts
import DesignSystem
import SwiftUI

/// A trophy case: a cup for each kind of challenge won and a plate for what is given along the way,
/// with how many times. In steel and plate colours, never gold. A trophy opens its story.
struct TrophyCase: View {
    let trophies: [TrophyCountRecord]
    let title: LocalizedStringKey
    /// Opens a trophy's story.
    let onOpen: (TrophyCountRecord) -> Void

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
                        Button {
                            onOpen(trophy)
                        } label: {
                            TrophyTile(trophy: trophy)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(Space.s4)
                .cardSurface()
            }
        }
    }

    private var ordered: [TrophyCountRecord] { Self.ordered(trophies) }

    /// Showing up first, then wins, so the case reads the same for everyone.
    static func ordered(_ trophies: [TrophyCountRecord]) -> [TrophyCountRecord] {
        ChallengeText.trophyOrder.compactMap { kind in trophies.first { $0.kind == kind } }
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
