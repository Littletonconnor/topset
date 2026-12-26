import Contracts
import Store

/// One card of Your progress: something Topset noticed in the log, an AI's
/// finding, or a chart the lifter pinned.
enum ProgressItem: Identifiable {
    case finding(HomeInsight, InsightRecord)
    case news(HomeHighlight)
    case chart(BuiltInWidget)

    /// Cards on Today; the rest are behind See all.
    static let shown = 3

    var id: String {
        switch self {
        case .finding(let insight, _): insight.id
        case .news(let news): news.id
        case .chart(let widget):
            (["pinned", widget.type.rawValue] + [widget.goalID?.rawValue].compactMap(\.self)).joined(separator: "-")
        }
    }

    /// Today's cards: this week's first news, the newest finding, the rest of
    /// the news, then the charts the lifter pinned less what the news already
    /// says, three in all. A finding is words more than picture, so it stands
    /// second, and it takes one of the three places, never a fourth.
    static func today(findings: [HomeInsight], news: [HomeHighlight], pinned: [ProgressItem]) -> [ProgressItem] {
        var said: Set<WidgetType> = []
        if news.contains(where: \.isRecord) { said.insert(.records) }
        if news.contains(where: { $0.id == HomeHighlight.monthChallengeID }) {
            said.insert(.consistency)
        }
        let charts = pinned.filter { item in
            if case .chart(let widget) = item { return !said.contains(widget.type) }
            return true
        }
        let noticed = news.map(Self.news)
        var cards = Array(noticed.prefix(1))
        cards += Self.findings(findings).prefix(1)
        cards += noticed.dropFirst()
        cards += charts
        return Array(cards.prefix(shown))
    }

    /// What changed on the Your progress page: every finding, then all the news.
    static func changes(findings: [HomeInsight], news: [HomeHighlight]) -> [ProgressItem] {
        Self.findings(findings) + news.map(Self.news)
    }

    /// The pinned charts, in the lifter's order, less the ones Today already draws: the week strip is the week
    /// and the calendar.
    static func pinned(_ items: [HomeItemRecord], insights: [String: HomeInsight]) -> [ProgressItem] {
        func charts(_ widgets: [BuiltInWidget]) -> [ProgressItem] {
            widgets.filter { ![.strength, .week, .calendar].contains($0.type) }.map(ProgressItem.chart)
        }
        return items.flatMap { item -> [ProgressItem] in
            switch item {
            case .widget(_, _, let widget): charts([widget])
            case .stack(_, _, let widgets): charts(widgets)
            case .insight(_, _, let id): findings([insights[id.rawValue]].compactMap(\.self))
            case .aiStack: []
            }
        }
    }

    private static func findings(_ insights: [HomeInsight]) -> [ProgressItem] {
        insights.compactMap { insight in insight.record.map { .finding(insight, $0) } }
    }
}
