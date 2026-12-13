import Contracts
import Foundation
import Training

/// Which widgets Home starts with and grows into, worked out from the log
/// alone. Until the lifter edits Home, Topset adds one newly eligible widget
/// a day in a fixed order; after the first edit it never adds or moves one.
public enum HomeStarter {
    /// How long the lifter has trained: picks the starting widgets.
    public enum Stage: String, Sendable {
        case beginner
        case building
        case advanced
    }

    /// What the log holds, for eligibility.
    public struct Facts: Equatable, Sendable {
        public var workouts = 0
        /// Days since the first workout.
        public var daysTraining = 0
        public var hasProgram = false
        public var records = 0
        /// The lift with the most sessions, for Strength.
        public var mainLift: String?
        public var sleepNights = 0
        public var weighIns = 0
        public var goals = 0
        /// An AI has posted at least one finding.
        public var hasInsights = false

        public init() {}
    }

    /// Fewer than 12 workouts is a beginner; said advanced in setup and at least 36 is advanced.
    public static func stage(experience: Experience, workouts: Int) -> Stage {
        if experience == .new || workouts < 12 { return .beginner }
        return experience == .advanced && workouts >= 36 ? .advanced : .building
    }

    /// The widgets each stage starts with, in order.
    static func starting(_ stage: Stage) -> [WidgetType] {
        switch stage {
        case .beginner: [.week, .calendar, .strength]
        case .building: [.week, .calendar, .strength, .records]
        case .advanced: [.week, .calendar, .strength, .volume, .program]
        }
    }

    /// A brand-new Home: the AI stack once an AI has posted, then the stage's
    /// starting widgets that have something to show.
    public static func firstItems(stage: Stage, facts: Facts) -> [HomeItemRecord] {
        var items: [HomeItemRecord] = facts.hasInsights ? [.aiStack(id: "ai", size: .medium)] : []
        for type in starting(stage) where adds(type, beside: items, facts) {
            items.append(item(type, stage, facts))
        }
        return items
    }

    static func item(_ type: WidgetType, _ stage: Stage, _ facts: Facts) -> HomeItemRecord {
        let widget = BuiltInWidget(type: type, exerciseID: type == .strength ? facts.mainLift : nil)
        let size = stage == .beginner && type == .strength ? .small : size(of: type)
        return .widget(id: "\(type.rawValue)-\(ULID.make())", size: size, widget: widget)
    }

    /// This week and Calendar draw the same seven days, so Topset adds only
    /// one: This week for a lifter with a program, Calendar for one without.
    public static func twin(of type: WidgetType) -> WidgetType? {
        switch type {
        case .week: .calendar
        case .calendar: .week
        default: nil
        }
    }

    /// Whether Topset would add `type` to these items on its own.
    static func adds(_ type: WidgetType, beside items: [HomeItemRecord], _ facts: Facts) -> Bool {
        let present = Set(items.flatMap(widgetTypes))
        guard !present.contains(type), isEligible(type, facts) else { return false }
        if let twin = twin(of: type), present.contains(twin) { return false }
        switch type {
        case .week: return facts.hasProgram
        case .calendar: return !facts.hasProgram
        default: return true
        }
    }

    /// An untouched Home without the Calendar Topset added beside This week
    /// before it knew better: the two drew the same week.
    public static func tidy(_ items: [HomeItemRecord]) -> [HomeItemRecord] {
        let types = items.flatMap(widgetTypes)
        guard types.contains(.week), types.contains(.calendar) else { return items }
        return items.filter { item in
            if case .widget(_, _, let widget) = item { return widget.type != .calendar }
            return true
        }
    }

    /// The widgets an early Home outlines, at most `limit`: ones Topset will
    /// add once the lifter logs more, in the order it adds them.
    public static func upcoming(after items: [HomeItemRecord], facts: Facts, limit: Int) -> [WidgetType] {
        let week: WidgetType = facts.hasProgram ? .week : .calendar
        var present = Set(items.flatMap(widgetTypes))
        var result: [WidgetType] = []
        for type in [week, .strength, .records, .program, .volume] where result.count < limit {
            let twinShown = twin(of: type).map { present.contains($0) } ?? false
            guard !present.contains(type), !twinShown, !isEligible(type, facts) else { continue }
            result.append(type)
            present.insert(type)
        }
        return result
    }

    /// The order Topset adds widgets in as they become eligible.
    static let growth: [WidgetType] = [.week, .calendar, .strength, .records, .program, .volume, .recovery]

    /// Whether a widget has enough to show.
    public static func isEligible(_ type: WidgetType, _ facts: Facts) -> Bool {
        switch type {
        case .strength: facts.mainLift != nil
        case .week: facts.hasProgram || facts.workouts > 0
        case .calendar: facts.workouts > 0
        case .records: facts.records > 0
        case .volume: facts.daysTraining >= 7
        case .program: facts.hasProgram
        case .consistency: facts.daysTraining >= 14
        case .recovery: facts.sleepNights >= 7
        case .bodyweight: facts.weighIns >= 3
        case .goal: facts.goals > 0
        }
    }

    /// The size a widget lands at when Topset adds it.
    public static func size(of type: WidgetType) -> WidgetSize {
        switch type {
        case .strength, .calendar, .volume: .medium
        default: .small
        }
    }

    /// The next item Topset would add to an untouched Home, or nil. The AI
    /// stack goes on top once an AI has posted; then widgets in stage order.
    public static func next(after items: [HomeItemRecord], stage: Stage, facts: Facts) -> HomeItemRecord? {
        let hasStack = items.contains { if case .aiStack = $0 { true } else { false } }
        if facts.hasInsights, !hasStack { return .aiStack(id: "ai", size: .medium) }
        let order = starting(stage) + growth
        guard let type = order.first(where: { adds($0, beside: items, facts) }) else { return nil }
        return item(type, stage, facts)
    }

    public static func widgetTypes(_ item: HomeItemRecord) -> [WidgetType] {
        switch item {
        case .widget(_, _, let widget): [widget.type]
        case .stack(_, _, let widgets): widgets.map(\.type)
        case .insight, .aiStack: []
        }
    }
}
