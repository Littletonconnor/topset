import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A day of runs and walks in its week, or one of them on its day's page: when,
/// how far, a stretch of the land as long as the distance with the runner or
/// walker at its end, then what it was, how long and the mile time.
struct RunListRow: View {
    /// "Mon" or "7:12 AM".
    private let when: String
    /// The same in full, for the largest text.
    private let whenInFull: String
    private let runMetres: Double
    private let walkMetres: Double
    /// The distance that fills the row's width.
    private let longest: Double
    private let detail: String
    /// The light when they went out, or set off first that day.
    private let light: TrailLight

    @Environment(\.dynamicTypeSize) private var typeSize

    /// A day's total.
    init(day: RunDay, longest: Double, words: RunningWords) {
        when = day.date.formatted(.dateTime.weekday(.abbreviated))
        whenInFull = day.date.formatted(.dateTime.weekday(.wide))
        runMetres = day.runMetres
        walkMetres = day.walkMetres
        self.longest = longest
        detail = words.day(day)
        light = TrailLight(at: day.outings.last?.startedAt ?? day.date)
    }

    /// One run or walk of a day.
    init(run: RunSummary, longest: Double, words: RunningWords) {
        when = run.startedAt.formatted(.dateTime.hour().minute())
        whenInFull = when
        runMetres = run.isWalk ? 0 : run.metres
        walkMetres = run.isWalk ? run.metres : 0
        self.longest = longest
        detail = words.detail(exerciseID: run.exerciseID, seconds: run.seconds, pace: run.pace(words.unit))
        light = TrailLight(at: run.startedAt)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            HStack(spacing: Space.s2) {
                Text(verbatim: DistanceUnit.long.text(runMetres + walkMetres))
                    .font(.topsetHeadline).monospacedDigit().foregroundStyle(Palette.ink)
                Spacer(minLength: Space.s2)
                if !typeSize.isAccessibilitySize {
                    Text(verbatim: when).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
                }
                Chevron()
            }
            .lineLimit(1)
            if !typeSize.isAccessibilitySize { land }
            Text(verbatim: typeSize.isAccessibilitySize ? "\(whenInFull) · \(detail)" : detail)
                .font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    /// A day with both has a stretch for each, the run first.
    private var land: some View {
        VStack(spacing: Space.s1) {
            if runMetres > 0 { OutingStrip(share: share(runMetres), isWalk: false, light: light) }
            if walkMetres > 0 { OutingStrip(share: share(walkMetres), isWalk: true, light: light) }
        }
    }

    private func share(_ metres: Double) -> Double { longest > 0 ? metres / longest : 0 }
}
