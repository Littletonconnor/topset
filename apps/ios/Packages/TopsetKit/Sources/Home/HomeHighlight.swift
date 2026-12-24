import Contracts
import DesignSystem
import Foundation
import Store
import SwiftUI
import Training

/// One thing Topset noticed in the log, written as a sentence: a lift's
/// estimated max moving, a record this week, your month's challenge, or last month's recap. Topset works these out
/// itself, so Highlights fill in with no AI.
struct HomeHighlight: Identifiable, Equatable {
    let id: String
    let systemImage: String
    let sentence: String
    let detail: String
    /// The line beside a strength highlight, oldest first; empty for none.
    let points: [Double]
    let route: HomeRoute

    /// The highlights for this week, a lift first. A lift counts once its line
    /// moves as far as its own page calls a change, and a record older than a
    /// week is old news, as is one the pinned Records card already shows. The
    /// lift is the most-trained one that moved and is not on a pinned card; one
    /// whose new best is already on Home, as a card or a row, isn't praised twice.
    static func from(
        _ data: HomeData, skipping pinned: Set<String> = [], recordsPinned: Bool = false,
        size: MonthChallenge.Size = .challenging
    ) -> [HomeHighlight] {
        var found: [HomeHighlight] = []
        let record = data.latestRecord
        let isNews = record.map { data.now.timeIntervalSince($0.date) < 7 * 86_400 } ?? false
        let praised = recordsPinned || isNews ? record?.exerciseID : nil
        let moved = data.liftRanking.lazy.filter { !pinned.contains($0) }.compactMap { data.lifts[$0] }
            .first { lift in
                guard let change = lift.trendChangeLb else { return false }
                return change < 0 || lift.exerciseID != praised
            }
        if let lift = moved, let change = lift.trendChangeLb, let now = lift.trend.last {
            let id = lift.exerciseID
            let amount = loadLabel(abs(change), whole: true)
            found.append(
                HomeHighlight(
                    id: "strength-\(id)", systemImage: "chart.line.uptrend.xyaxis",
                    sentence: change > 0
                        ? "\(lift.name) est. max is up \(amount)" : "\(lift.name) est. max is down \(amount)",
                    detail: "\(loadLabel(now, whole: true)) now · last 12 weeks", points: lift.trend,
                    route: .exercise(id: id)))
        }
        if !recordsPinned, isNews, let record {
            found.append(
                HomeHighlight(
                    id: "record-\(record.name)-\(record.dayText)", systemImage: "star.fill",
                    sentence: "New best on \(record.name)", detail: "\(record.setText) · \(record.dayText)",
                    points: [], route: .exercise(id: record.exerciseID)))
        }
        if let month = monthChallenge(data, size: size) { found.append(month) }
        return found
    }

    /// The first recap not opened yet: "Your November recap" / "14 days trained".
    static func recap(_ offers: [RecapOffer], opened: String) -> HomeHighlight? {
        guard let offer = offers.first(where: { !$0.isOpened(in: opened) }) else { return nil }
        let name =
            switch offer.period {
            case .month(let start): start.formatted(.dateTime.month(.wide))
            case .year(let start): start.formatted(.dateTime.year())
            }
        return HomeHighlight(
            id: "recap-\(offer.period.key())", systemImage: "calendar", sentence: "Your \(name) recap",
            detail: offer.days == 1 ? "1 day trained" : "\(offer.days) days trained", points: [],
            route: .recap(offer.period))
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
                ? reachedDetail(done: challenge.done, target: challenge.target)
                : "\(challenge.done) so far · \(left) to go",
            points: [], route: .calendar)
    }

    /// "9 days, 1 past your goal", or "8 days, right on your goal".
    static func reachedDetail(done: Int, target: Int) -> String {
        done > target ? "\(done) days, \(done - target) past your goal" : "\(done) days, right on your goal"
    }
}

/// Highlights on Home: the connected AI's findings first, then what Topset
/// noticed, all as rows in one card. Takes no space with nothing to say.
struct HighlightsSection: View {
    let highlights: [HomeHighlight]
    let findings: [HomeInsight]
    let hasAI: Bool
    let handlers: InsightHandlers
    let now: Date
    let onRoute: (HomeRoute) -> Void
    /// Resizes your month's challenge, from its row's long-press menu.
    var onSize: (MonthChallenge.Size) -> Void = { _ in }

    /// At most two findings show; the next waits until one is cleared.
    static let findingRows = 2

    private var shownFindings: [HomeInsight] {
        guard hasAI else { return [] }
        return Array(findings.filter { $0.record != nil }.prefix(Self.findingRows))
    }

    var body: some View {
        if !highlights.isEmpty || !shownFindings.isEmpty {
            HomeSection("Highlights") { rows }
        }
    }

    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(Array(shownFindings.enumerated()), id: \.element.id) { index, finding in
                if index > 0 { divider }
                if let record = finding.record { findingRow(finding, record) }
            }
            ForEach(Array(highlights.enumerated()), id: \.element.id) { index, highlight in
                if index > 0 || !shownFindings.isEmpty { divider }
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

    private var divider: some View {
        Divider().overlay(Palette.separator).padding(.leading, Space.s4)
    }

    /// A finding opens its own screen; long-press, or a swipe left on iOS 27,
    /// holds Pin, Show less and Clear.
    private func findingRow(_ finding: HomeInsight, _ record: InsightRecord) -> some View {
        Button {
            handlers.open(finding)
        } label: {
            FindingRow(record: record, now: now)
        }
        .buttonStyle(.plain)
        .contextMenu { InsightMenu(insight: finding, handlers: handlers) }
        .findingSwipe(finding, handlers: handlers)
        .accessibilityAction(named: Text("Clear")) { handlers.dismiss(finding) }
        .onAppear { handlers.seen(finding) }
        .motionTransition(.fade)
    }
}

extension View {
    /// Clear and Pin behind a swipe left, where the system offers swipes on
    /// cards (iOS 27); on iOS 26 the long-press menu holds them.
    @ViewBuilder
    fileprivate func findingSwipe(_ finding: HomeInsight, handlers: InsightHandlers) -> some View {
        if #available(iOS 27, *) {
            swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button("Clear", systemImage: "xmark", role: .destructive) { handlers.dismiss(finding) }
                Button(finding.pinned ? "Unpin" : "Pin", systemImage: finding.pinned ? "pin.slash" : "pin") {
                    handlers.pin(finding, !finding.pinned)
                }
            }
        } else {
            self
        }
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
                StrengthLine(points: highlight.points, tint: Palette.statusUp).frame(width: 72, height: 32)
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
