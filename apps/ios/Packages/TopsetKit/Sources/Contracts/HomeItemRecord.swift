import Foundation

/// The charts a lifter can pin, each answering one question.
public enum WidgetType: String, Codable, CaseIterable, Hashable, Sendable {
    case records
    case volume
    case program
    case consistency
    case recovery
    case bodyweight
    case goal
    case wilks
}

/// One pinned card: `HomeItem` in packages/schema/src/home.ts.
public enum HomeItemRecord: Encodable, Hashable, Sendable, Identifiable {
    case widget(id: String, type: WidgetType)
    /// A finding the lifter pinned.
    case insight(id: String, insightID: InsightID)

    public var id: String {
        switch self {
        case .widget(let id, _), .insight(let id, _): id
        }
    }

    enum CodingKeys: String, CodingKey {
        case kind
        case id
        case size
        case widget
        case insightID = "insight_id"
        case widgets
    }

    enum WidgetKeys: String, CodingKey {
        case type
        case exerciseID = "exercise_id"
        case goalID = "goal_id"
    }

    /// Every card is one size; the wire format still names it, and a chart's lift and goal.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode("medium", forKey: .size)
        switch self {
        case .widget(_, let type):
            try container.encode("widget", forKey: .kind)
            var widget = container.nestedContainer(keyedBy: WidgetKeys.self, forKey: .widget)
            try widget.encode(type, forKey: .type)
            try widget.encodeNil(forKey: .exerciseID)
            try widget.encodeNil(forKey: .goalID)
        case .insight(_, let insightID):
            try container.encode("insight", forKey: .kind)
            try container.encode(insightID, forKey: .insightID)
        }
    }
}

/// The pinned cards, read from any version's layout: a stack becomes its
/// charts, one card each, and what Topset no longer draws is left out.
public struct HomeItemList: Decodable, Sendable {
    public let items: [HomeItemRecord]

    /// The longest id the server takes.
    static let longestID = 40

    public init(from decoder: any Decoder) throws {
        var list = try decoder.unkeyedContainer()
        var items: [HomeItemRecord] = []
        var charts: Set<WidgetType> = []
        while !list.isAtEnd {
            for item in try list.decode(Saved.self).items {
                // Two stacks could hold the same chart.
                if case .widget(_, let type) = item, !charts.insert(type).inserted { continue }
                items.append(item)
            }
        }
        self.items = items
    }

    /// One saved item, which can hold several cards or none.
    private struct Saved: Decodable {
        let items: [HomeItemRecord]

        private struct Chart: Decodable {
            let type: String
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: HomeItemRecord.CodingKeys.self)
            let id = try container.decode(String.self, forKey: .id)
            switch try container.decode(String.self, forKey: .kind) {
            case "widget":
                let type = WidgetType(rawValue: try container.decode(Chart.self, forKey: .widget).type)
                items = type.map { [.widget(id: id, type: $0)] } ?? []
            case "insight":
                items = [.insight(id: id, insightID: try container.decode(InsightID.self, forKey: .insightID))]
            case "stack":
                let types = try container.decode([Chart].self, forKey: .widgets).map { WidgetType(rawValue: $0.type) }
                items = types.enumerated().compactMap { place, type in
                    type.map { .widget(id: String("\(place)-\(id)".prefix(HomeItemList.longestID)), type: $0) }
                }
            default: items = []
            }
        }
    }
}
