import Charts
import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI

/// One AI finding as a row of Your progress, beside what Topset noticed: the
/// sentence with Topset's numbers in indigo, who wrote it and when under it,
/// and the finding's own picture on the right. Everything else is one tap
/// away, on the finding's own screen.
struct FindingRow: View {
    let record: InsightRecord
    let now: Date

    var body: some View {
        ProgressRow(
            mark: .symbol("sparkles", tint: Palette.dataSleep),
            title: Text(InsightHeadline.text(record.headline, figures: record.figures, tint: Palette.dataSleep)),
            detail: "\(record.author) · \(FindingByline.when(record.updatedAt, now: now))",
            picture: Self.picture(record))
    }

    /// Counts that read as bars, one per period.
    static let counted: Set<String> = ["hard_sets", "sessions", "records"]

    /// Weekly bars for a count (sets, sessions), a line for anything else with
    /// a series, and nothing when there is no series.
    static func picture(_ record: InsightRecord) -> ProgressPicture? {
        record.figures.first { $0.series.count > 1 }.map { figure in
            let values = figure.series.map(\.value)
            return counted.contains(figure.metric)
                ? .bars(Array(values.suffix(6))) : .line(values, tint: StrengthLine.tint(figure.metric))
        }
    }
}

/// "✦ Claude · today": who wrote a finding and when, under its sentence.
struct FindingByline: View {
    let author: String
    let date: Date
    let now: Date

    var body: some View {
        HStack(spacing: Space.s1) {
            Image(systemName: "sparkles").foregroundStyle(Palette.dataSleep).accessibilityHidden(true)
            Text(verbatim: "\(author) · \(Self.when(date, now: now))")
        }
        .font(.topsetFootnote)
        .foregroundStyle(Palette.ink2)
        .lineLimit(1)
    }

    /// "today", "yesterday", a weekday within the week, then "Dec 14".
    static func when(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        let days =
            calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now))
            .day ?? 0
        switch days {
        case ...0: return String(localized: "today")
        case 1: return String(localized: "yesterday")
        case 2...6: return date.formatted(.dateTime.weekday(.wide))
        default: return date.formatted(.dateTime.month(.abbreviated).day())
        }
    }
}

/// Small bars, oldest first, the latest at full strength and the rest faded.
struct FindingBars: View {
    let values: [Double]

    var body: some View {
        Chart(Array(values.enumerated()), id: \.offset) { point in
            BarMark(x: .value("Week", point.offset), y: .value("Count", point.element), width: .ratio(0.6))
                .foregroundStyle(Palette.dataSleep.opacity(point.offset == values.count - 1 ? 1 : 0.35))
                .clipShape(.rect(cornerRadius: 2))
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: 0...max(values.max() ?? 1, 1))
        .accessibilityHidden(true)
    }
}
