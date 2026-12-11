import Foundation

/// Where a tap on a widget or the Live Activity opens the app: topset:// URLs
/// that the widgets write and `AppFeature` reads.
public nonisolated enum DeepLink: Hashable, Sendable {
    /// The running workout, or Home when none runs.
    case workout
    /// An exercise's history and chart, by catalog id.
    case exercise(String)

    public static let scheme = "topset"

    /// The URL to hand WidgetKit; nil only for an id that is not a valid path.
    public var url: URL? {
        var components = URLComponents()
        components.scheme = Self.scheme
        switch self {
        case .workout: components.host = "workout"
        case .exercise(let id):
            components.host = "exercise"
            components.path = "/\(id)"
        }
        return components.url
    }

    /// The link a URL names, or nil for anything else.
    public init?(url: URL) {
        guard url.scheme == Self.scheme else { return nil }
        let id = url.pathComponents.dropFirst().first
        switch url.host() {
        case "workout": self = .workout
        case "exercise":
            guard let id, !id.isEmpty else { return nil }
            self = .exercise(id)
        default: return nil
        }
    }
}
