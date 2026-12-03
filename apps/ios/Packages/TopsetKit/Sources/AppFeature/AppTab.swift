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
        case .home: "Home"
        case .programs: "Programs"
        case .history: "History"
        case .you: "You"
        }
    }

    /// The SF Symbol for the tab.
    var symbol: String {
        switch self {
        case .home: "house"
        case .programs: "list.bullet.rectangle"
        case .history: "calendar"
        case .you: "person.crop.circle"
        }
    }
}
