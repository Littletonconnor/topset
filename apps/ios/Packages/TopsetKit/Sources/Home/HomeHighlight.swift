import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One thing Topset noticed in the log, written as a sentence: a lift's
/// estimated max moving, a record this week, or your month's challenge. Topset works these out
/// itself, so Highlights fill in with no AI.
struct HomeHighlight: Identifiable, Equatable {
    let id: String
    let systemImage: String
    let sentence: String
    let detail: String
    /// The line beside a strength highlight, oldest first; empty for none.
    let points: [Double]
    let route: HomeRoute

    /// The highlights for this week, a lift first. A change under 2.5 lb is
    /// noise, and a record older than a week is old news. The lift is the
    /// most-trained one that moved and is not already on a pinned card.
    static func from(
        _ data: HomeData, skipping pinned: Set<String> = [], size: MonthChallenge.Size = .challenging
    ) -> [HomeHighlight] {
        var found: [HomeHighlight] = []
        let moved = data.liftRanking.lazy.filter { !pinned.contains($0) }.compactMap { data.lifts[$0] }
            .first { abs($0.changeLb ?? 0) >= 2.5 }
        if let lift = moved, let change = lift.changeLb {
            let id = lift.exerciseID
            let amount = loadLabel(abs(change), whole: true)
            found.append(
                HomeHighlight(
                    id: "strength-\(id)", systemImage: "chart.line.uptrend.xyaxis",
                    sentence: change > 0
                        ? "\(lift.name) est. max is up \(amount)" : "\(lift.name) est. max is down \(amount)",
                    detail: "\(loadLabel(lift.e1rmLb, whole: true)) now · last 12 weeks", points: lift.points,
                    route: .exercise(id: id)))
        }
        if let record = data.latestRecord, data.now.timeIntervalSince(record.date) < 7 * 86_400 {
            found.append(
                HomeHighlight(
                    id: "record-\(record.name)-\(record.dayText)", systemImage: "star.fill",
                    sentence: "New best on \(record.name)", detail: "\(record.setText) · \(record.dayText)",
                    points: [], route: .exercise(id: record.exerciseID)))
        }
        if let month = monthChallenge(data, size: size) { found.append(month) }
        return found
    }

    static let monthChallengeID = "month-challenge"

    /// "Train 14 days in December" / "9 so far · 5 to go", from the months
    /// before; nil before a full month of training.
    static func monthChallenge(_ data: HomeData, size: MonthChallenge.Size) -> HomeHighlight? {
        guard let this = data.months.last,
            let challenge = MonthChallenge(
                before: data.monthsBefore, done: this.trained, daysInMonth: this.days.count, size: size)
        else { return nil }
        let month = data.now.formatted(.dateTime.month(.wide))
        let left = challenge.target - challenge.done
        return HomeHighlight(
            id: monthChallengeID, systemImage: challenge.reached ? "checkmark.seal" : "calendar",
            sentence: challenge.reached
                ? "\(month)’s challenge done" : "Train \(challenge.target) days in \(month)",
            detail: challenge.reached
                ? "\(challenge.done) days so far, \(challenge.target) asked"
                : "\(challenge.done) so far · \(left) to go",
            points: [], route: .history)
    }
}

/// Highlights on Home: the connected AI's findings first, stacked like
/// notifications, then what Topset noticed. Takes no space with nothing to say.
struct HighlightsSection: View {
    let highlights: [HomeHighlight]
    let findings: [HomeInsight]
    let hasAI: Bool
    let handlers: InsightHandlers
    let onRoute: (HomeRoute) -> Void
    /// Resizes your month's challenge, from its row's long-press menu.
    var onSize: (MonthChallenge.Size) -> Void = { _ in }

    var body: some View {
        if !highlights.isEmpty || (hasAI && !findings.isEmpty) {
            HomeSection("Highlights") {
                VStack(spacing: Space.s3) {
                    if hasAI, !findings.isEmpty {
                        AIStack(insights: findings, size: .medium, hasAI: true, handlers: handlers)
                    }
                    if !highlights.isEmpty { rows }
                }
            }
        }
    }

    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(Array(highlights.enumerated()), id: \.element.id) { index, highlight in
                if index > 0 { Divider().overlay(Palette.separator).padding(.leading, Space.s4) }
                Button {
                    onRoute(highlight.route)
                } label: {
                    HighlightRow(highlight: highlight)
                }
                .buttonStyle(.plain)
                .zoomSource(highlight.route.zoomID)
                .contextMenu {
                    if highlight.id == HomeHighlight.monthChallengeID { sizeMenu }
                }
            }
        }
        .cardSurface()
    }
}

extension HighlightsSection {
    @ViewBuilder
    fileprivate var sizeMenu: some View {
        Button("Easy: your usual month") { onSize(.easy) }
        Button("Challenging: one day more") { onSize(.challenging) }
        Button("Stretch: three days more") { onSize(.stretch) }
    }
}

/// A highlight's sentence, its figures under it, and its line or symbol on the right.
private struct HighlightRow: View {
    let highlight: HomeHighlight

    var body: some View {
        HStack(spacing: Space.s3) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: highlight.sentence).font(.topsetHeadline).foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: highlight.detail).font(.topsetFootnote).foregroundStyle(Palette.ink2)
            }
            Spacer(minLength: Space.s2)
            if highlight.points.count > 1 {
                StrengthLine(points: highlight.points).frame(width: 72, height: 32)
            } else {
                Image(systemName: highlight.systemImage).font(.topsetSymbolRow)
                    .foregroundStyle(highlight.systemImage == "star.fill" ? Palette.record : Palette.ink)
                    .accessibilityHidden(true)
            }
            Chevron()
        }
        .padding(.horizontal, Space.s4)
        .padding(.vertical, Space.s3)
        .frame(minHeight: HitTarget.min + Space.s3)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
