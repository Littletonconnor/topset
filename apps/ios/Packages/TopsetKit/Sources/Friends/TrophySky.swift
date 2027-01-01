import Contracts
import DesignSystem
import SwiftUI

/// The top of Past challenges: what was won on a sky as wide as the screen, and a cup for each kind of challenge
/// standing on the ground, with how many of each under it. More than four run on past the edge, to swipe along.
struct TrophySky: View {
    /// "Past challenges", "You and Jo".
    let title: String
    let past: PastRaces
    let place: SkyPlace
    let light: TrailLight
    /// Opens a cup's story; nil where the cups are only the ones won against one friend.
    var onOpen: ((TrophyCountRecord) -> Void)?

    /// Wider for larger text, so "Push-ups" never breaks mid-word.
    @ScaledMetric(relativeTo: .footnote) private var wide: CGFloat = 84

    private static let cup: CGFloat = 82
    /// How far down its plinth a cup meets the ground behind it.
    private static let standing: CGFloat = 70

    var body: some View {
        if past.cups.isEmpty {
            SkyHeader(.land, place: place, light: light) {
                SkyWords(eyebrow: title, title: String(localized: "Win one for a cup"))
            } ground: {
                EmptyView()
            }
        } else {
            SkyStage(place: place, light: light, height: nil) {
                words
            } chart: {
                row.padding(.top, Space.s4)
            } ground: {
                EmptyView()
            } sky: { chart in
                let floor = chart.minY + Space.s4 + Self.standing
                // No plate in the sky: the cups are the only things to look at.
                OpenSky(
                    light: light, clear: chart.minY + Space.s4, floor: floor, plate: CGPoint(x: chart.midX, y: floor),
                    radius: 0,
                    isLow: true)
            }
        }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(verbatim: title).font(.topsetHeadline)
            Text(past.won, format: .number).numberStyle(.hero)
            Text(verbatim: past.wonLine).font(.topsetLargeTitle)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var row: some View {
        let room = place.width - Space.s3 * 2
        // A fifth cup shows at the edge, so the row reads as one to swipe.
        let column = max(past.cups.count > 4 ? room / 4.4 : room / 4, min(wide, 220))
        return ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 0) {
                ForEach(past.cups) { trophy in
                    if let onOpen {
                        Button {
                            onOpen(trophy)
                        } label: {
                            cup(trophy)
                        }
                        .buttonStyle(.plain)
                        .frame(width: column)
                    } else {
                        cup(trophy).frame(width: column)
                    }
                }
            }
            .padding(.horizontal, Space.s3)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
    }

    private func cup(_ trophy: TrophyCountRecord) -> some View {
        VStack(spacing: 0) {
            TrophyPicture(kind: trophy.kind, width: Self.cup / TrophyCup.tall)
            Text(trophy.count, format: .number)
                .font(.topsetTitle3)
                .monospacedDigit()
                .padding(.top, Space.s3)
            Text(verbatim: trophy.kind.shortName)
                .font(.topsetFootnote)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Space.s1)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: trophy.kind.shortName))
        .accessibilityValue(Text(verbatim: TrophyStoryText.line(trophy.kind, trophy.count)))
    }
}
