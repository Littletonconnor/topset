import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// A day of runs and walks in its week, or one of them on its day's page: when,
/// what it was and how long, then how far over the mile time.
struct RunListRow: View {
    /// "Mon, Dec 21" or "7:12 AM".
    private let when: String
    private let detail: String
    private let distance: String
    private let pace: String?

    /// A day's total.
    init(day: RunDay, words: RunningWords) {
        when = words.date(day.date)
        detail = words.what(day)
        distance = DistanceUnit.long.text(day.metres)
        pace = day.pace.map(words.pace)
    }

    /// One run or walk of a day.
    init(run: RunSummary, words: RunningWords) {
        when = run.startedAt.formatted(.dateTime.hour().minute())
        detail = words.detail(exerciseID: run.exerciseID, seconds: run.seconds, pace: nil)
        distance = DistanceUnit.long.text(run.metres)
        pace = run.pace(words.unit).map(words.pace)
    }

    var body: some View {
        CardioRow(day: when, detail: detail, value: distance) {
            if let pace {
                Text(verbatim: pace).font(.topsetFootnote).monospacedDigit().foregroundStyle(Palette.ink2)
            }
        }
    }
}
