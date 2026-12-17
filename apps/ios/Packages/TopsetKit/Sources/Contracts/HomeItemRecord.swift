import Foundation

/// small: one column, one row. medium: two columns, one row. large: two columns, two rows.
public enum WidgetSize: String, Codable, CaseIterable, Hashable, Sendable {
    case small
    case medium
    case large
}

/// The built-in widgets, each answering one question.
public enum WidgetType: String, Codable, CaseIterable, Hashable, Sendable {
    case strength
    case week
    case calendar
    case records
    case volume
    case program
    case consistency
    case recovery
    case bodyweight
    case goal
    case wilks
}

/// A widget and what it shows: the lifts for Strength, the goal for Goal, otherwise nothing.
public struct BuiltInWidget: Codable, Hashable, Sendable {
    /// Strength shows at most this many lifts.
    public static let maxLifts = 3

    public var type: WidgetType
    /// "back-squat": the one lift older phones set for Strength. Never the
    /// lifter's choice, so Strength reads `exerciseIDs` instead.
    public var exerciseID: String?
    /// Strength's lifts, in the order the lifter chose them. Empty: the three
    /// most-trained.
    public var exerciseIDs: [String]
    public var goalID: LifterGoalID?

    public init(type: WidgetType, exerciseID: String? = nil, exerciseIDs: [String] = [], goalID: LifterGoalID? = nil) {
        self.type = type
        self.exerciseID = exerciseID
        self.exerciseIDs = exerciseIDs
        self.goalID = goalID
    }

    enum CodingKeys: String, CodingKey {
        case type
        case exerciseID = "exercise_id"
        case exerciseIDs = "exercise_ids"
        case goalID = "goal_id"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decode(WidgetType.self, forKey: .type)
        exerciseID = try container.decodeIfPresent(String.self, forKey: .exerciseID)
        exerciseIDs = try container.decodeIfPresent([String].self, forKey: .exerciseIDs) ?? []
        goalID = try container.decodeIfPresent(LifterGoalID.self, forKey: .goalID)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(type, forKey: .type)
        try container.encode(exerciseID, forKey: .exerciseID)
        if !exerciseIDs.isEmpty { try container.encode(exerciseIDs, forKey: .exerciseIDs) }
        try container.encode(goalID, forKey: .goalID)
    }
}

/// One thing on Home: `HomeItem` in packages/schema/src/home.ts.
public enum HomeItemRecord: Codable, Hashable, Sendable, Identifiable {
    case widget(id: String, size: WidgetSize, widget: BuiltInWidget)
    /// An insight the lifter pinned out of the AI stack.
    case insight(id: String, size: WidgetSize, insightID: InsightID)
    /// Widgets of one size dropped on each other; pages sideways.
    case stack(id: String, size: WidgetSize, widgets: [BuiltInWidget])
    /// Where the connected AIs' findings land. Medium or large; at most one.
    case aiStack(id: String, size: WidgetSize)

    public var id: String {
        switch self {
        case .widget(let id, _, _), .insight(let id, _, _), .stack(let id, _, _), .aiStack(let id, _): id
        }
    }

    public var size: WidgetSize {
        switch self {
        case .widget(_, let size, _), .insight(_, let size, _), .stack(_, let size, _), .aiStack(_, let size): size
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

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let id = try container.decode(String.self, forKey: .id)
        let size = try container.decode(WidgetSize.self, forKey: .size)
        switch try container.decode(String.self, forKey: .kind) {
        case "widget":
            self = .widget(id: id, size: size, widget: try container.decode(BuiltInWidget.self, forKey: .widget))
        case "insight":
            self = .insight(id: id, size: size, insightID: try container.decode(InsightID.self, forKey: .insightID))
        case "stack":
            self = .stack(id: id, size: size, widgets: try container.decode([BuiltInWidget].self, forKey: .widgets))
        case "ai_stack": self = .aiStack(id: id, size: size)
        case let other:
            throw DecodingError.dataCorruptedError(
                forKey: .kind, in: container, debugDescription: "Unknown Home item kind \(other)")
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(size, forKey: .size)
        switch self {
        case .widget(_, _, let widget):
            try container.encode("widget", forKey: .kind)
            try container.encode(widget, forKey: .widget)
        case .insight(_, _, let insightID):
            try container.encode("insight", forKey: .kind)
            try container.encode(insightID, forKey: .insightID)
        case .stack(_, _, let widgets):
            try container.encode("stack", forKey: .kind)
            try container.encode(widgets, forKey: .widgets)
        case .aiStack:
            try container.encode("ai_stack", forKey: .kind)
        }
    }

    /// The same item at another size.
    public func resized(to size: WidgetSize) -> Self {
        switch self {
        case .widget(let id, _, let widget): .widget(id: id, size: size, widget: widget)
        case .insight(let id, _, let insightID): .insight(id: id, size: size, insightID: insightID)
        case .stack(let id, _, let widgets): .stack(id: id, size: size, widgets: widgets)
        case .aiStack(let id, _): .aiStack(id: id, size: size == .small ? .medium : size)
        }
    }
}
