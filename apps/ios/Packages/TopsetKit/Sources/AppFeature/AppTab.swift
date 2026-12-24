import DesignSystem
import SwiftUI

/// The tabs, in order. Friends lives on Today, not in a tab of its own.
/// Settings sits behind You instead of a tab of its own, and actions such as
/// Start workout are buttons on screens, never tabs.
public enum AppTab: String, CaseIterable, Hashable, Sendable {
    case home
    /// Train: the program and workouts under Lifting, then Cardio.
    case programs
    case history
    case you

    /// The one-word label under the icon.
    var title: String {
        switch self {
        case .home: "Today"
        case .programs: "Train"
        case .history: "History"
        case .you: "You"
        }
    }

    /// The tab's SF Symbol, in outline. The tab bar fills the selected tab's
    /// symbol itself, as every system tab bar does.
    var symbol: String {
        switch self {
        case .home: "house"
        case .programs: "dumbbell"
        case .history: "clock.arrow.circlepath"
        case .you: "person"
        }
    }

    /// The tab's title over its symbol.
    var label: some View {
        Label(title, systemImage: symbol)
    }
}
