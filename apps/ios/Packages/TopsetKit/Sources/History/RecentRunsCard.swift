import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A run beside the lifter's last few, or a walk beside theirs: how far each
/// one went as a bar, with this one in its colour and its distance over it.
struct RecentRunsCard: View {
    /// Oldest first, this one among them.
    let runs: [RunSummary]
    let current: RunSummary

    private static let height: CGFloat = 84

    var body: some View {
        let most = runs.map(\.metres).max() ?? 0
        Card {
            VStack(alignment: .leading, spacing: Space.s3) {
                Text(current.isWalk ? "Beside your last walks" : "Beside your last runs")
                    .font(.topsetHeadline).foregroundStyle(Palette.ink)
                HStack(alignment: .bottom, spacing: Space.s2) {
                    ForEach(runs) { run in bar(run, share: most > 0 ? run.metres / most : 0) }
                }
                .frame(maxWidth: .infinity)
                HStack {
                    if let first = runs.first { Text(verbatim: day(first)) }
                    Spacer()
                    if let last = runs.last { Text(verbatim: day(last)) }
                }
                .font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(current.isWalk ? "Beside your last walks" : "Beside your last runs"))
        .accessibilityValue(
            Text(
                verbatim: runs.map { "\(day($0)), \(DistanceUnit.long.text($0.metres))" }.joined(separator: "; ")))
    }

    private func bar(_ run: RunSummary, share: Double) -> some View {
        let isCurrent = run.id == current.id
        let color = run.isWalk ? Palette.dataWalk : Palette.dataRun
        return VStack(spacing: Space.s1) {
            if isCurrent {
                Text(verbatim: decimalText(DistanceUnit.long.value(ofMetres: run.metres)))
                    .font(.caption.weight(.semibold)).monospacedDigit().foregroundStyle(Palette.ink)
                    .fixedSize().frame(width: 0)
            }
            UnevenRoundedRectangle(topLeadingRadius: Radius.sm / 3, topTrailingRadius: Radius.sm / 3)
                .fill(isCurrent ? color : Palette.fillControlStrong)
                .frame(maxWidth: 24)
                .frame(height: max(4, Self.height * share))
        }
        .frame(maxWidth: .infinity)
    }

    private func day(_ run: RunSummary) -> String {
        run.startedAt.formatted(.dateTime.month(.abbreviated).day())
    }
}
