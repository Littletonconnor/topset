import Contracts
import DesignSystem
import SwiftUI

/// Draws one built-in widget at its size from Home's data.
struct WidgetView: View {
    let widget: BuiltInWidget
    let size: WidgetSize
    let data: HomeData
    let onRoute: (HomeRoute) -> Void
    let onSetGoal: () -> Void

    var body: some View {
        switch widget.type {
        case .strength:
            StrengthWidget(lift: (widget.exerciseID ?? data.mainLift).flatMap { data.lifts[$0] }, size: sizeClass)
                .onTapGesture { if let id = widget.exerciseID ?? data.mainLift { onRoute(.exercise(id: id)) } }
                .zoomSource((widget.exerciseID ?? data.mainLift).flatMap { HomeRoute.exercise(id: $0).zoomID })
        case .week: WeekWidget(data: data, size: sizeClass).onTapGesture { onRoute(.programs) }
        case .calendar: CalendarWidget(data: data, size: sizeClass) { onRoute(.history) }
        case .records:
            RecordsWidget(data: data, size: sizeClass)
                .onTapGesture { if let id = data.latestRecord?.exerciseID { onRoute(.exercise(id: id)) } }
                .zoomSource(data.latestRecord.flatMap { HomeRoute.exercise(id: $0.exerciseID).zoomID })
        case .volume: VolumeWidget(data: data, size: sizeClass)
        case .program: ProgramWidget(data: data, size: sizeClass).onTapGesture { onRoute(.programs) }
        case .consistency: ConsistencyWidget(data: data, size: sizeClass).onTapGesture { onRoute(.history) }
        case .recovery: RecoveryWidget(data: data, size: sizeClass) { onRoute(.connectHealth) }
        case .bodyweight:
            BodyweightWidget(data: data, size: sizeClass).onTapGesture { onRoute(.body) }
                .zoomSource(HomeRoute.body.zoomID)
        case .goal:
            GoalWidget(
                goal: data.goals.first { $0.id == widget.goalID?.rawValue } ?? data.goals.first, size: sizeClass,
                onAdd: onSetGoal)
        case .wilks: WilksWidget(data: data, size: sizeClass, onRoute: onRoute)
        }
    }

    private var sizeClass: WidgetSizeClass { WidgetSizeClass(size) }
}

extension WidgetSizeClass {
    init(_ size: WidgetSize) {
        switch size {
        case .small: self = .small
        case .medium: self = .medium
        case .large: self = .large
        }
    }
}

extension WidgetType {
    /// The widget's name in the gallery and menus.
    var title: String {
        switch self {
        case .strength: String(localized: "Strength")
        case .week: String(localized: "Week")
        case .calendar: String(localized: "Calendar")
        case .records: String(localized: "Records")
        case .volume: String(localized: "Hard sets")
        case .program: String(localized: "Program")
        case .consistency: String(localized: "Consistency")
        case .recovery: String(localized: "Recovery")
        case .bodyweight: String(localized: "Bodyweight")
        case .goal: String(localized: "Goal")
        case .wilks: String(localized: "Wilks")
        }
    }

    /// The one question it answers, under its name in the gallery.
    var question: String {
        switch self {
        case .strength: String(localized: "Am I getting stronger?")
        case .week: String(localized: "Am I training enough?")
        case .calendar: String(localized: "When did I lift?")
        case .records: String(localized: "What did I beat?")
        case .volume: String(localized: "Is each muscle getting enough?")
        case .program: String(localized: "Where am I in the block?")
        case .consistency: String(localized: "Do I show up?")
        case .recovery: String(localized: "Am I sleeping enough?")
        case .bodyweight: String(localized: "Where is my weight heading?")
        case .goal: String(localized: "How far to my target?")
        case .wilks: String(localized: "How strong am I for my size?")
        }
    }

    var systemImage: String {
        switch self {
        case .strength: "chart.line.uptrend.xyaxis"
        case .week, .calendar: "calendar"
        case .records: "trophy.fill"
        case .volume: "square.stack.3d.up.fill"
        case .program: "list.bullet.rectangle"
        case .consistency: "checkmark.seal.fill"
        case .recovery: "moon.fill"
        case .bodyweight: "figure"
        case .goal: "flag.fill"
        case .wilks: "trophy"
        }
    }
}
