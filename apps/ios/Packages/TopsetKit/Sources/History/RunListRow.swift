import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A day of runs and walks in its week, or one of them on its day's page: when,
/// how far, a bar as long as the distance (blue for runs, teal for walks), then
/// what it was, how long and the mile time.
struct RunListRow: View {
    /// "Mon" or "7:12 AM".
    private let when: String
    /// The same in full, for the largest text.
    private let whenInFull: String
    private let runMetres: Double
    private let walkMetres: Double
    /// The distance a full bar stands for.
    private let longest: Double
    private let detail: String
    /// A whole day's row, which starts with a weekday rather than a time.
    private let isDay: Bool

    @ScaledMetric(relativeTo: .footnote) private var dayWidth: CGFloat = 34
    @ScaledMetric(relativeTo: .footnote) private var timeWidth: CGFloat = 58
    @ScaledMetric(relativeTo: .body) private var distanceWidth: CGFloat = 74
    @Environment(\.dynamicTypeSize) private var typeSize

    /// A day's total.
    init(day: RunDay, longest: Double, words: RunningWords) {
        when = day.date.formatted(.dateTime.weekday(.abbreviated))
        whenInFull = day.date.formatted(.dateTime.weekday(.wide))
        runMetres = day.runMetres
        walkMetres = day.walkMetres
        self.longest = longest
        detail = words.day(day)
        isDay = true
    }

    /// One run or walk of a day.
    init(run: RunSummary, longest: Double, words: RunningWords) {
        when = run.startedAt.formatted(.dateTime.hour().minute())
        whenInFull = when
        runMetres = run.isWalk ? 0 : run.metres
        walkMetres = run.isWalk ? run.metres : 0
        self.longest = longest
        detail = words.detail(exerciseID: run.exerciseID, seconds: run.seconds, pace: run.pace(words.unit))
        isDay = false
    }

    var body: some View {
        HStack(spacing: Space.s3) {
            if !typeSize.isAccessibilitySize {
                Text(verbatim: when)
                    .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                    .lineLimit(1)
                    .frame(width: isDay ? dayWidth : timeWidth, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: Space.s1) {
                HStack(spacing: Space.s2) {
                    Text(verbatim: DistanceUnit.long.text(runMetres + walkMetres))
                        .font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
                        .lineLimit(1).fixedSize()
                        .frame(minWidth: distanceWidth, alignment: .leading)
                    if !typeSize.isAccessibilitySize { bar }
                }
                Text(verbatim: typeSize.isAccessibilitySize ? "\(whenInFull) · \(detail)" : detail)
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

    /// Runs first and walks after them, as the chart stacks them.
    private var bar: some View {
        GeometryReader { proxy in
            let metres = runMetres + walkMetres
            let share = longest > 0 ? min(1, metres / longest) : 0
            let width = max(proxy.size.height, proxy.size.width * share)
            HStack(spacing: runMetres > 0 && walkMetres > 0 ? 2 : 0) {
                if runMetres > 0 {
                    Rectangle().fill(Palette.dataRun).frame(width: width * runMetres / metres)
                }
                if walkMetres > 0 { Rectangle().fill(Palette.dataWalk) }
            }
            .frame(width: width, alignment: .leading)
            .clipShape(.capsule)
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}
