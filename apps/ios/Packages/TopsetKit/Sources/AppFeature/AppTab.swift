import DesignSystem
import SwiftUI

/// The four tabs, in order. Settings sits behind You instead of a fifth tab,
/// and actions such as Start workout are buttons on screens, never tabs.
public enum AppTab: String, CaseIterable, Hashable, Sendable {
    case home
    case programs
    case history
    case you

    /// The one-word label under the icon.
    var title: String {
        switch self {
        case .home: "Today"
        case .programs: "Programs"
        case .history: "History"
        case .you: "You"
        }
    }

    /// The tab's glyph: the outline, or the filled form while it is the
    /// selected tab, as system tab bars do.
    func symbol(selected: Bool) -> String {
        let outline =
            switch self {
            case .home: "house"
            case .programs: "list.bullet.rectangle"
            case .history: "calendar"
            case .you: "person"
            }
        return selected ? outline + ".fill" : outline
    }

    /// The tab's title over Topset's glyph, filled while it is the selected tab.
    func label(selection: AppTab) -> some View {
        Label(title, glyph: symbol(selected: selection == self))
    }
}
