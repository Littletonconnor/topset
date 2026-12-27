import Contracts
import DesignSystem
import SwiftUI

/// Draws one pinned chart from Home's data.
struct WidgetView: View {
    let type: WidgetType
    let data: HomeData
    let onRoute: (HomeRoute) -> Void

    var body: some View {
        switch type {
        case .records:
            RecordsWidget(data: data)
                .onTapGesture { if let id = data.latestRecord?.exerciseID { onRoute(.exercise(id: id)) } }
                .zoomSource(data.latestRecord.flatMap { HomeRoute.exercise(id: $0.exerciseID).zoomID })
        case .volume: VolumeWidget(data: data)
        case .program:
            ProgramWidget(data: data) { onRoute(.newProgram(.forMe)) }.onTapGesture { onRoute(.programs) }
        case .consistency: ConsistencyWidget(data: data).onTapGesture { onRoute(.calendar) }
        case .recovery: RecoveryWidget(data: data) { onRoute(.connectHealth) }
        case .bodyweight:
            BodyweightWidget(data: data) { onRoute(.body) }.onTapGesture { onRoute(.body) }
                .zoomSource(HomeRoute.body.zoomID)
        case .goal: GoalWidget(goal: data.goal, hasProgram: data.program != nil, onRoute: onRoute)
        case .wilks: WilksWidget(data: data, onRoute: onRoute)
        }
    }
}

extension WidgetType {
    /// The widget's name: on its card, in Edit Pinned and in menus, the same everywhere.
    var title: String {
        switch self {
        case .records: String(localized: "Records")
        case .volume: String(localized: "Sets per muscle")
        case .program: String(localized: "Program")
        case .consistency: String(localized: "Days trained")
        case .recovery: String(localized: "Sleep")
        case .bodyweight: String(localized: "Body weight")
        case .goal: String(localized: "Goal")
        case .wilks: String(localized: "Wilks")
        }
    }

    /// The one question it answers, under its name in the gallery.
    var question: String {
        switch self {
        case .records: String(localized: "What did I beat?")
        case .volume: String(localized: "Is each muscle getting enough?")
        case .program: String(localized: "How far through am I?")
        case .consistency: String(localized: "Am I showing up?")
        case .recovery: String(localized: "Am I sleeping enough?")
        case .bodyweight: String(localized: "Where is it heading?")
        case .goal: String(localized: "How far to my target?")
        case .wilks: String(localized: "How strong am I for my size?")
        }
    }

    var systemImage: String {
        switch self {
        case .records: "star.fill"
        case .volume: "chart.bar.fill"
        case .program: "list.bullet.rectangle"
        case .consistency: "checkmark.seal.fill"
        case .recovery: "moon.fill"
        case .bodyweight: "figure"
        case .goal: "flag.fill"
        case .wilks: "trophy.fill"
        }
    }
}
