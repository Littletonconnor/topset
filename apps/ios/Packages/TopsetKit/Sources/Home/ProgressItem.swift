import Contracts
import Store
import Training

/// One row of Your progress: an AI's finding, something Topset noticed in the
/// log, or a number the lifter pinned.
enum ProgressItem: Identifiable {
    case finding(HomeInsight, InsightRecord)
    case news(HomeHighlight)
    case number(PinnedNumber)

    /// Rows on Today; the rest are behind See all.
    static let shown = 3

    var id: String {
        switch self {
        case .finding(let insight, _): insight.id
        case .news(let news): news.id
        case .number(let number): "pinned-\(number.id)"
        }
    }

    /// Today's rows: the newest finding, this week's news, then the numbers the
    /// lifter pinned, three in all. A finding takes one of the three places, never a fourth.
    static func today(findings: [HomeInsight], news: [HomeHighlight], pinned: [ProgressItem]) -> [ProgressItem] {
        let rows = Self.findings(findings).prefix(1) + news.map(Self.news) + pinned
        return Array(rows.prefix(shown))
    }

    /// What changed on the Your progress page: every finding, then all the news.
    static func changes(findings: [HomeInsight], news: [HomeHighlight]) -> [ProgressItem] {
        Self.findings(findings) + news.map(Self.news)
    }

    /// The pinned charts as rows, in the lifter's order, less what the news already says.
    static func pinned(
        _ items: [HomeItemRecord], insights: [String: HomeInsight], data: HomeData, scale: Wilks.Scale?,
        news: [HomeHighlight]
    ) -> [ProgressItem] {
        var said: Set<WidgetType> = []
        if news.contains(where: \.isRecord) { said.insert(.records) }
        if news.contains(where: { $0.id == HomeHighlight.monthChallengeID }) { said.insert(.consistency) }
        func numbers(_ widgets: [BuiltInWidget]) -> [ProgressItem] {
            widgets.filter { !said.contains($0.type) }
                .compactMap { PinnedNumber.of($0, in: data, scale: scale) }.map(ProgressItem.number)
        }
        return items.flatMap { item -> [ProgressItem] in
            switch item {
            case .widget(_, _, let widget): numbers([widget])
            case .stack(_, _, let widgets): numbers(widgets)
            case .insight(_, _, let id): findings([insights[id.rawValue]].compactMap(\.self))
            case .aiStack: []
            }
        }
    }

    private static func findings(_ insights: [HomeInsight]) -> [ProgressItem] {
        insights.compactMap { insight in insight.record.map { .finding(insight, $0) } }
    }
}
