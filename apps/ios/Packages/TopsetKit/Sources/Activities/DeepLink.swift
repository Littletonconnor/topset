import Foundation

/// Where a tap on a widget, the Live Activity or a notification opens the
/// app: topset:// URLs that the widgets and notifications write and
/// `AppFeature` reads, and the https app links an AI's chat hands out
/// (https://mcp.gettopset.app/open/proposals/<id>), which name the same screens.
public nonisolated enum DeepLink: Hashable, Sendable {
    /// The running workout, or Home when none runs.
    case workout
    /// An exercise's history and chart, by catalog id.
    case exercise(String)
    /// An AI's draft, on its review screen.
    case proposal(String)
    /// Program › Reports.
    case reports

    public static let scheme = "topset"
    /// The host whose /open/ links the app claims.
    public static let appLinkHost = "mcp.gettopset.app"

    /// The URL to hand WidgetKit; nil only for an id that is not a valid path.
    public var url: URL? {
        var components = URLComponents()
        components.scheme = Self.scheme
        switch self {
        case .workout: components.host = "workout"
        case .exercise(let id):
            components.host = "exercise"
            components.path = "/\(id)"
        case .proposal(let id):
            components.host = "proposals"
            components.path = "/\(id)"
        case .reports: components.host = "reports"
        }
        return components.url
    }

    /// The link a URL names, or nil for anything else.
    public init?(url: URL) {
        let host: String?
        let id: String?
        let isAppLink = url.scheme == "https" && url.host() == Self.appLinkHost
        if url.scheme == Self.scheme {
            host = url.host()
            id = url.pathComponents.dropFirst().first
        } else if isAppLink, url.pathComponents.dropFirst().first == "open" {
            host = url.pathComponents.dropFirst(2).first
            id = url.pathComponents.dropFirst(3).first
        } else {
            return nil
        }
        switch host {
        case "workout": self = .workout
        case "exercise":
            guard let id, !id.isEmpty else { return nil }
            self = .exercise(id)
        case "proposals":
            guard let id, !id.isEmpty else { return nil }
            self = .proposal(id)
        case "reports": self = .reports
        default: return nil
        }
    }
}
