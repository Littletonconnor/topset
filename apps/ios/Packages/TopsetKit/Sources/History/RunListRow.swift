import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One run or walk in its week: the weekday, how far, a bar as long as the
/// distance (blue for a run, teal for a walk), then where, how long and the mile time.
struct RunListRow: View {
    let run: RunSummary
    /// The bar's length against the longest one, 0 to 1.
    let share: Double
    let words: RunningWords

    @ScaledMetric(relativeTo: .footnote) private var dayWidth: CGFloat = 34
    @ScaledMetric(relativeTo: .body) private var distanceWidth: CGFloat = 74
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: Space.s3) {
            if !typeSize.isAccessibilitySize {
                Text(verbatim: run.startedAt.formatted(.dateTime.weekday(.abbreviated)))
                    .font(.topsetFootnote).foregroundStyle(Palette.ink2)
                    .frame(width: dayWidth, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: Space.s1) {
                HStack(spacing: Space.s2) {
                    Text(verbatim: DistanceUnit.long.text(run.metres))
                        .font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
                        .lineLimit(1).fixedSize()
                        .frame(minWidth: distanceWidth, alignment: .leading)
                    if !typeSize.isAccessibilitySize { bar }
                }
                Text(verbatim: detail)
                    .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: 0)
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var bar: some View {
        GeometryReader { proxy in
            Capsule().fill(run.isWalk ? Palette.dataWalk : Palette.dataRun)
                .frame(width: max(proxy.size.height, proxy.size.width * share))
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }

    private var detail: String {
        let text = words.detail(exerciseID: run.exerciseID, seconds: run.seconds, pace: run.pace(words.unit))
        guard typeSize.isAccessibilitySize else { return text }
        return "\(run.startedAt.formatted(.dateTime.weekday(.wide))) · \(text)"
    }
}
